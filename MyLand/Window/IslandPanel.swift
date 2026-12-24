import AppKit
import SwiftUI

/// A transparent panel that floats above the menu bar and takes the
/// keyboard only for the quick note.
final class IslandPanel: NSPanel {
    /// True only while the note is on show, so nothing else takes the keyboard.
    var allowsTyping: () -> Bool = { false }

    init(content: some View) {
        super.init(contentRect: CGRect(origin: .zero, size: IslandLayout.windowSize),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered,
                   defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovable = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]

        let host = IslandHostingView(rootView: content)
        // The notch counts as an unsafe area; the island must draw there.
        host.safeAreaRegions = []
        host.sizingOptions = []
        contentView = host
    }

    override var canBecomeKey: Bool { allowsTyping() }
    override var canBecomeMain: Bool { false }

    /// AppKit would otherwise move the window below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

/// Lets buttons react to the first click, although the panel is rarely key.
private final class IslandHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
