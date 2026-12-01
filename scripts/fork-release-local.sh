#!/usr/bin/env bash
# Fork-only (avegancafe/sol): builds Sol.app on this Mac, signs it with the
# fork's self-signed certificate, and publishes it as the latest GitHub
# release, which Kyle's Juliet bootstrap installs. This is the release path:
# GitHub's macOS runners rarely pick up this repo's jobs, so
# .github/workflows/fork-release.yml only runs when dispatched by hand.
#
#   scripts/fork-release-local.sh setup-cert   # once per Mac that cuts releases
#   scripts/fork-release-local.sh release      # after every push to main
#
# See AGENTS.md ("Releases are built by hand").
set -eo pipefail

SIGN_CN="Sol Fork Signing (avegancafe)"
REPO="avegancafe/sol"

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}
step() { printf '\n==> %s\n' "$*"; }

sign_id() {
  security find-identity -p codesigning 2> /dev/null \
    | awk -v cn="\"$SIGN_CN\"" 'index($0, cn) {print $2; exit}'
}

# Creates the signing certificate, imports it into the login keychain, and
# stores it as the SOL_SIGN_P12 / SOL_SIGN_P12_PASSWORD secrets so a
# dispatched CI run signs with the same identity. Run it once; a new
# certificate changes the app's designated requirement, so Sol's
# Accessibility/Calendar grants have to be re-added after the next install.
setup_cert() {
  [[ -z "$(sign_id)" ]] || die "an identity named \"$SIGN_CN\" is already in your keychain; use it (or delete it in Keychain Access first)"
  command -v gh > /dev/null || die "gh is required"
  local tmp
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  (
    umask 077
    cd "$tmp"
    openssl rand -hex 24 > pw
    cat > cert.cnf << EOF
[req]
distinguished_name=dn
x509_extensions=ext
prompt=no
[dn]
CN=$SIGN_CN
[ext]
basicConstraints=critical,CA:false
keyUsage=critical,digitalSignature
extendedKeyUsage=critical,codeSigning
subjectKeyIdentifier=hash
EOF
    openssl req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem \
      -days 3650 -config cert.cnf 2> /dev/null
    # Apple's security tool can't read the AES/SHA-256 PKCS#12 that
    # OpenSSL 3+ writes; the system LibreSSL writes the legacy format it reads.
    /usr/bin/openssl pkcs12 -export -inkey key.pem -in cert.pem -name "$SIGN_CN" \
      -passout file:pw -out sign.p12
    security import sign.p12 -k "$HOME/Library/Keychains/login.keychain-db" \
      -P "$(cat pw)" -T /usr/bin/codesign > /dev/null
    base64 -i sign.p12 | gh secret set SOL_SIGN_P12 -R "$REPO"
    gh secret set SOL_SIGN_P12_PASSWORD -R "$REPO" < pw
  )
  printf 'Imported "%s" (%s) and updated the %s signing secrets.\n' "$SIGN_CN" "$(sign_id)" "$REPO"
  printf 'The first codesign run asks for keychain access: choose Always Allow.\n'
}

release() {
  [[ "$(uname -s)" == Darwin ]] || die "releases build on macOS"
  local root
  root=$(git rev-parse --show-toplevel)
  cd "$root"
  command -v gh > /dev/null || die "gh is required"
  command -v mise > /dev/null || die "mise is required (it provides bun and ruby)"
  local id
  id=$(sign_id)
  [[ -n "$id" ]] || die "no \"$SIGN_CN\" identity in your keychain; run: scripts/fork-release-local.sh setup-cert"

  step "Checking the checkout"
  git fetch -q origin main
  [[ -z "$(git status --porcelain)" ]] || die "the working tree isn't clean"
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] \
    || die "HEAD isn't origin/main; release only what's pushed to main"
  local sha short
  sha=$(git rev-parse HEAD)
  short=${sha:0:7}

  # Same tools as CI: only mise.toml's [tools] table, from a scratch config,
  # because its postinstall hook rewrites the pod setup.
  step "Installing bun + ruby (mise)"
  local tools
  tools=$(mktemp -d)
  sed -n '/^\[tools\]/,/^\[/{/^\[tools\]/p;/^\[/!p;}' mise.toml > "$tools/mise.toml"
  (cd "$tools" && mise trust -q mise.toml && mise install -q)
  PATH="$(cd "$tools" && mise bin-paths | paste -sd: -):$PATH"
  export PATH
  # The bundle phase would upload source maps to upstream's Sentry org.
  export SENTRY_DISABLE_AUTO_UPLOAD=true
  xcodebuild -version

  step "Dependencies"
  # Gitignored upstream; an empty DSN keeps Sentry off.
  printf "export const SentryDSN = ''\n" > src/env.ts
  bun install --frozen-lockfile
  bundle install
  (cd macos && bundle exec pod install)

  step "Building"
  rm -rf build/local
  xcodebuild -workspace macos/sol.xcworkspace -scheme release \
    -configuration Release -derivedDataPath build/local \
    CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
    build

  step "Signing with $SIGN_CN ($id)"
  local app out
  app=$(find build/local/Build/Products/Release -maxdepth 1 -name '*.app' | head -1)
  [[ -n "$app" ]] || die "the build produced no .app"
  out=$(mktemp -d)
  ditto "$app" "$out/Sol.app"
  local bundle_id
  bundle_id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$out/Sol.app/Contents/Info.plist")
  [[ "$bundle_id" == com.ospfranco.sol ]] || die "unexpected bundle id $bundle_id"
  # Inside out, without the hardened runtime: its library validation needs a
  # Team ID, so dyld would refuse Sparkle. LaunchAtLogin's copy-helper script
  # re-signs the helper with an empty identity, so re-sign it too.
  local helper="$out/Sol.app/Contents/Library/LoginItems/LaunchAtLoginHelper.app"
  if [[ -d "$helper" ]]; then
    codesign --force --sign "$id" --preserve-metadata=entitlements "$helper"
  fi
  codesign --force --sign "$id" --preserve-metadata=entitlements "$out/Sol.app"
  codesign --verify --deep --strict "$out/Sol.app"
  codesign --verify -R="certificate leaf = H\"$id\"" "$out/Sol.app"
  codesign -d -r- "$out/Sol.app"

  step "Packaging"
  # ditto keeps the frameworks' symlinks, which the signature covers.
  (cd "$out" && ditto -c -k --sequesterRsrc --keepParent Sol.app Sol.zip \
    && shasum -a 256 Sol.zip > Sol.zip.sha256)

  step "Publishing"
  local tag version
  tag="fork-$(date -u +%Y%m%d)-$short"
  version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$out/Sol.app/Contents/Info.plist")
  if gh release view "$tag" -R "$REPO" > /dev/null 2>&1; then
    gh release upload "$tag" "$out/Sol.zip" "$out/Sol.zip.sha256" -R "$REPO" --clobber
  else
    # --latest is explicit so a rebase can't reorder which release is latest.
    gh release create "$tag" "$out/Sol.zip" "$out/Sol.zip.sha256" -R "$REPO" \
      --target "$sha" --latest \
      --title "Sol fork $version ($short)" \
      --notes "Built by hand from $sha ($version), signed with \"$SIGN_CN\" (certificate leaf $id). Not notarized; Juliet bootstrap installs it."
  fi
  rm -rf "$out" "$tools"
  printf '\nPublished %s. Install it: juliet-bootstrap --enable=extension\n' "$tag"
}

case "${1:-}" in
  setup-cert) setup_cert ;;
  release) release ;;
  *)
    printf 'usage: %s setup-cert|release\n' "$0" >&2
    exit 2
    ;;
esac
