import Foundation

struct DarkMode {

  private static let prefix = "tell application \"System Events\" to tell appearance preferences to"

  static var isEnabled: Bool {
    get {
      return UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
    }
    set {
      toggle(force: newValue)
    }
  }

  static func toggle(force: Bool? = nil) {
    let value = force.map(String.init) ?? "not dark mode"
    let _ = AppleScriptHelper.runAppleScript("\(prefix) set dark mode to \(value)")
  }
}

// Fork-only (avegancafe/sol): user theme from the `theme` key of
// ~/.config/sol/config.json. Every key is optional; with no `theme`, Sol
// behaves exactly like upstream. Read once at launch, so changes need a
// restart.
struct SolTheme {
  static let config: [String: Any] = {
    let path = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent(".config/sol/config.json")
    guard
      let data = try? Data(contentsOf: path),
      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let theme = json["theme"] as? [String: Any]
    else { return [:] }
    return theme
  }()

  /// "dark" or "light" forces NSApp's appearance; anything else follows macOS.
  static func applyAppearance() {
    switch config["appearance"] as? String {
    case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
    case "light": NSApp.appearance = NSAppearance(named: .aqua)
    default: break
    }
  }

  static func color(_ key: String) -> NSColor? {
    guard let hex = config[key] as? String else { return nil }
    return NSColor(hex: hex as NSString)
  }

  /// Theme accent as #RRGGBB, else the macOS accent color.
  static var accentHex: String {
    (color("accent") ?? NSColor.controlAccentColor).hexString
  }
}
