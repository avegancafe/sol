# avegancafe/sol: notes for agents

This is Kyle's fork of [ospfranco/sol](https://github.com/ospfranco/sol). It adds
theme colours from `~/.config/sol/config.json` (`src/theme.ts`,
`DarkMode.swift`), plus a few fixes. Kyle's Juliet bootstrap (juliet-kyle,
`setup-kyle-sol-fork`) installs the **latest GitHub release** of this repo on
his Macs. Keep fork-only changes in their own files where possible, so
rebasing onto upstream stays cheap.

## ⚠️ CRITICAL: releases are built by hand

**Merging or pushing to `main` does NOT ship anything.** No CI builds or
publishes a release on push. GitHub's hosted macOS runners don't pick up this
repo's jobs (they queue, then get cancelled with "not acquired by Runner"), so
`.github/workflows/fork-release.yml` is `workflow_dispatch` only.

After **every** change on `main` that should reach Kyle's Macs, someone has to
build and publish a release on a Mac:

```sh
git switch main && git pull --ff-only
scripts/fork-release-local.sh release
```

Then install it with `juliet-bootstrap --enable=extension`.

If you're an agent and you merged or pushed to `main`, **say so explicitly in
your final report**, along with the release command above. Don't imply the
change is live until a release is published and installed.

### What `release` does

It mirrors the workflow:

1. Refuses to run unless the tree is clean and `HEAD` is `origin/main`.
2. Installs bun and ruby from `mise.toml`'s `[tools]` table.
3. Runs `bun install`, `bundle install` and `pod install`.
4. Builds with `xcodebuild` into `build/local`.
5. Signs the app and its LaunchAtLogin helper with the fork's certificate,
   without the hardened runtime, because Sparkle needs a Team ID for library
   validation.
6. Zips `Sol.zip` and writes `Sol.zip.sha256`.
7. Creates the `fork-YYYYMMDD-<sha7>` release, marked `--latest`.

### Signing certificate

Releases are signed with the self-signed **"Sol Fork Signing (avegancafe)"**
certificate, not ad-hoc. macOS ties Sol's Accessibility and Calendar grants to
the app's designated requirement. With a stable certificate that is
`identifier "com.ospfranco.sol" and certificate leaf = H"…"`, the same on
every release, so the grants survive updates. An ad-hoc signature uses the code
hash instead, which changes with every build.

- **One-time setup on a Mac that cuts releases:**
  `scripts/fork-release-local.sh setup-cert`. It does three things:
  - creates the certificate
  - imports it into the login keychain
  - sets the `SOL_SIGN_P12` / `SOL_SIGN_P12_PASSWORD` repo secrets, which the
    dispatched workflow uses

  On the first signing, macOS asks for keychain access. Choose **Always Allow**.
- **Never sign a release ad-hoc or with a different certificate.** Doing so
  revokes Sol's permissions on every Mac. Juliet's bootstrap recognises the
  fork by the certificate's CN (or an old ad-hoc build).
- **Releasing from another Mac:** export the identity from Keychain Access as
  a `.p12` and import it there. If you run `setup-cert` on a second Mac
  instead, it creates a different certificate.
