import AppKit

/// Lets the user drag a rectangle on any screen, like Apple's screenshot tool.
@MainActor
final class AreaSelector {
    struct Selection {
        let displayID: CGDirectDisplayID
        /// In points from the top left corner of the display.
        let rect: CGRect
    }

    private var panels: [NSPanel] = []
    private var continuation: CheckedContinuation<Selection?, Never>?

    /// Returns nil when the user pressed Esc or only clicked.
    func select() async -> Selection? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            for screen in NSScreen.screens { cover(screen) }
            let underPointer = panels.first { $0.frame.contains(NSEvent.mouseLocation) } ?? panels.first
            guard let underPointer else { return finish(nil) }
            underPointer.makeKey()
        }
    }

    private func cover(_ screen: NSScreen) {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        else { return }
        let panel = SelectionPanel(contentRect: screen.frame,
                                   styleMask: [.borderless, .nonactivatingPanel],
                                   backing: .buffered,
                                   defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        let view = SelectionView(frame: CGRect(origin: .zero, size: screen.frame.size))
        view.onFinish = { [weak self] rect in
            self?.finish(rect.map { Selection(displayID: CGDirectDisplayID(number.uint32Value), rect: $0) })
        }
        panel.contentView = view
        panel.initialFirstResponder = view
        panel.setFrame(screen.frame, display: true)
        panel.orderFrontRegardless()
        panels.append(panel)
    }

    private func finish(_ selection: Selection?) {
        panels.forEach { $0.orderOut(nil) }
        panels = []
        continuation?.resume(returning: selection)
        continuation = nil
    }
}

private final class SelectionPanel: NSPanel {
    /// Needed for the Esc key.
    override var canBecomeKey: Bool { true }

    /// AppKit would otherwise keep the panel below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

private final class SelectionView: NSView {
    private static let escapeKey: UInt16 = 53
    private static let smallestSide: CGFloat = 4

    var onFinish: ((CGRect?) -> Void)?
    private var start: CGPoint?
    private var selection: CGRect = .zero { didSet { needsDisplay = true } }

    /// Counts from the top left, like the screenshot does.
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.25).setFill()
        bounds.fill()
        guard !selection.isEmpty else { return }
        // Not fully clear: macOS sends clicks on clear pixels to the window below.
        NSColor.black.withAlphaComponent(0.01).setFill()
        selection.fill(using: .copy)
        NSColor.white.setStroke()
        NSBezierPath(rect: selection.insetBy(dx: -0.5, dy: -0.5)).stroke()
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeKey()
        start = convert(event.locationInWindow, from: nil)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start else { return }
        let end = convert(event.locationInWindow, from: nil)
        selection = CGRect(x: min(start.x, end.x), y: min(start.y, end.y),
                           width: abs(end.x - start.x), height: abs(end.y - start.y))
            .intersection(bounds)
            .integral
    }

    override func mouseUp(with event: NSEvent) {
        guard start != nil else { return }
        let isLargeEnough = min(selection.width, selection.height) >= Self.smallestSide
        onFinish?(isLargeEnough ? selection : nil)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == Self.escapeKey { onFinish?(nil) } else { super.keyDown(with: event) }
    }
}
