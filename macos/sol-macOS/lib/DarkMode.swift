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
// ~/.config/sol/config.json, either a preset name ("bamboo") or an object
// with the same keys as a preset. Every key is optional; with no `theme`, Sol
// behaves exactly like upstream. Re-read on each access; Settings > Theme
// calls apply() and reloads the JS bundle to switch.
struct SolTheme {
  static let presets: [String: [String: Any]] = [
    "bamboo": [
      "appearance": "dark",
      "accent": "#8fb573",
      "background": "#252623",
      "foreground": "#f1e9d2",
      "border": "#f1e9d21a",
      "neutral": [
        "50": "#faf6ea", "100": "#f6f0de", "200": "#f1e9d2", "300": "#d6cfba",
        "400": "#b8b3a0", "500": "#878478", "600": "#5b5e5a", "700": "#3a3d37",
        "800": "#2f312c", "900": "#252623", "950": "#1c1e1b",
      ],
    ]
  ]

  static var config: [String: Any] {
    let path = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent(".config/sol/config.json")
    guard
      let data = try? Data(contentsOf: path),
      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { return [:] }
    if let name = json["theme"] as? String {
      return presets[name] ?? [:]
    }
    return json["theme"] as? [String: Any] ?? [:]
  }

  /// "dark" or "light" forces NSApp's appearance; anything else follows macOS.
  static func applyAppearance() {
    switch config["appearance"] as? String {
    case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
    case "light": NSApp.appearance = NSAppearance(named: .aqua)
    default: NSApp.appearance = nil
    }
  }

  /// Re-applies the parts of the theme that live outside the JS bundle.
  static func apply() {
    applyAppearance()
    for case let panel as Panel in NSApp.windows {
      panel.applyThemeBackground()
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
