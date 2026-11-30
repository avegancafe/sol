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

    // Fork-only: a solid theme background over the blur. The RN root view is
    // added later, so it stays on top.
    if let background = SolTheme.color("background") {
      let backgroundView = NSView(frame: .zero)
      backgroundView.translatesAutoresizingMaskIntoConstraints = false
      backgroundView.wantsLayer = true
      backgroundView.layer?.backgroundColor = background.cgColor
      effectView.addSubview(backgroundView)
      NSLayoutConstraint.activate([
        backgroundView.leadingAnchor.constraint(equalTo: effectView.leadingAnchor),
        backgroundView.trailingAnchor.constraint(equalTo: effectView.trailingAnchor),
        backgroundView.topAnchor.constraint(equalTo: effectView.topAnchor),
        backgroundView.bottomAnchor.constraint(equalTo: effectView.bottomAnchor),
      ])
    }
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
