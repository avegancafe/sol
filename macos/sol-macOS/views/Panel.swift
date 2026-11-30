import Foundation

let appDelegate = NSApp.delegate as? AppDelegate

final class Panel: NSPanel, NSWindowDelegate {
  init(contentRect: NSRect) {
    super.init(
      contentRect: contentRect,
      styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )

    self.hasShadow = true
    self.level = .floating
    self.collectionBehavior.insert(.fullScreenAuxiliary)
    self.collectionBehavior.insert(.canJoinAllSpaces)
    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true
    self.isMovableByWindowBackground = true
    self.isReleasedWhenClosed = false
    self.isOpaque = false
    self.delegate = self
    self.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.2)

    let effectView = NSVisualEffectView(
      frame: .zero
    )
    effectView.autoresizingMask = [.width, .height]
    effectView.material = .headerView
    effectView.blendingMode = .behindWindow
    effectView.state = .active

    self.contentView = effectView
    self.contentView!.wantsLayer = true

    // Fork-only: a solid theme background over the blur, hidden without one.
    // The RN root view is added later, so it stays on top.
    themeBackgroundView.translatesAutoresizingMaskIntoConstraints = false
    themeBackgroundView.wantsLayer = true
    effectView.addSubview(themeBackgroundView)
    NSLayoutConstraint.activate([
      themeBackgroundView.leadingAnchor.constraint(equalTo: effectView.leadingAnchor),
      themeBackgroundView.trailingAnchor.constraint(equalTo: effectView.trailingAnchor),
      themeBackgroundView.topAnchor.constraint(equalTo: effectView.topAnchor),
      themeBackgroundView.bottomAnchor.constraint(equalTo: effectView.bottomAnchor),
    ])
    applyThemeBackground()
  }

  private let themeBackgroundView = NSView(frame: .zero)

  func applyThemeBackground() {
    let background = SolTheme.color("background")
    themeBackgroundView.layer?.backgroundColor = background?.cgColor
    themeBackgroundView.isHidden = background == nil
  }

  override var canBecomeKey: Bool {
    return true
  }

  override var canBecomeMain: Bool {
    return true
  }

  func windowDidResignKey(_ notification: Notification) {
    DispatchQueue.main.async {
      PanelManager.shared.hideWindow()
    }
  }
}
