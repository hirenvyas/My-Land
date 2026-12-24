import AppKit
import SwiftUI

/// Places the panel on the right screen and turns pointer movement into
/// opening and closing.
@MainActor
final class IslandWindowController: NSObject {
    private let model: IslandModel
    private let panel: IslandPanel
    private var screenFrame: CGRect = .zero
    /// Mouse movement outside this area can't matter and is ignored.
    private var watchedArea: CGRect = .zero

    private var monitors: [Any] = []
    private var poll: Timer?
    private var hoverTask: Task<Void, Never>?
    private var isPointerInside = false

    /// A file is being dragged from another app.
    private var isDraggingFile = false
    private var dragCountAtMouseDown = NSPasteboard(name: .drag).changeCount

    private static let expandDelay = Duration.milliseconds(120)
    private static let collapseDelay = Duration.milliseconds(250)
    private static let escapeKey: UInt16 = 53

    init(model: IslandModel) {
        self.model = model
        panel = IslandPanel(content: IslandView(model: model))
        super.init()
        panel.allowsTyping = { [weak model] in
            MainActor.assumeIsolated { model.map { $0.isExpanded && $0.tab == .note } ?? false }
        }
        placeOnScreen()
        panel.orderFrontRegardless()

        let center = NotificationCenter.default
        center.addObserver(self,
                           selector: #selector(screensChanged(_:)),
                           name: NSApplication.didChangeScreenParametersNotification,
                           object: nil)
        center.addObserver(self,
                           selector: #selector(panelLostKeyboard(_:)),
                           name: NSWindow.didResignKeyNotification,
                           object: panel)
        watchEvents()
    }

    // MARK: Screen

    @objc private func screensChanged(_ notification: Notification) {
        placeOnScreen()
    }

    /// Uses the screen with a notch. If there is none (older Mac, desktop
    /// Mac, lid closed), uses the main display with a floating pill.
    private func placeOnScreen() {
        let screens = NSScreen.screens
        guard let screen = screens.first(where: { Self.metrics(of: $0).hasNotch }) ?? screens.first
        else { return }
        model.notch = Self.metrics(of: screen)
        screenFrame = screen.frame
        let size = IslandLayout.windowSize
        watchedArea = CGRect(x: screenFrame.midX - size.width / 2,
                             y: screenFrame.maxY - 120,
                             width: size.width,
                             height: 130)
        panel.setFrame(CGRect(x: screenFrame.midX - size.width / 2,
                              y: screenFrame.maxY - size.height,
                              width: size.width,
                              height: size.height),
                       display: true)
        pointerMoved()
    }

    private static func metrics(of screen: NSScreen) -> NotchMetrics {
        NotchMetrics.measure(leftAreaMaxX: screen.auxiliaryTopLeftArea?.maxX,
                             rightAreaMinX: screen.auxiliaryTopRightArea?.minX,
                             safeAreaTop: screen.safeAreaInsets.top)
    }

    // MARK: Events

    /// The panel ignores the mouse unless the pointer is on the black shape,
    /// so the menu bar and windows around it keep working. Watching the
    /// mouse needs no permission.
    private func watchEvents() {
        let mouse: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDown, .leftMouseDragged, .leftMouseUp]
        let global = NSEvent.addGlobalMonitorForEvents(matching: mouse) { [weak self] event in
            let type = event.type
            MainActor.assumeIsolated { self?.handleOtherApp(type) }
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .keyDown]) { [weak self] event in
            // While an area is selected for a screenshot, Esc belongs to that.
            let isEscape = event.type == .keyDown && event.keyCode == Self.escapeKey && event.window is IslandPanel
            MainActor.assumeIsolated {
                if isEscape { self?.close() } else { self?.pointerMoved() }
            }
            return isEscape ? nil : event
        }
        monitors = [global, local].compactMap { $0 }
    }

    /// Mouse events that went to another app, including file drags.
    private func handleOtherApp(_ type: NSEvent.EventType) {
        // Called for every mouse movement on the Mac, so leave quickly.
        let isMovement = type == .mouseMoved || type == .leftMouseDragged
        if isMovement, !isPointerInside, !isDraggingFile, !watchedArea.contains(NSEvent.mouseLocation) { return }

        switch type {
        case .leftMouseDown:
            dragCountAtMouseDown = NSPasteboard(name: .drag).changeCount
            // A click elsewhere ends typing in the note.
            if panel.isKeyWindow { close() }
        case .leftMouseDragged where !isDraggingFile:
            let dragBoard = NSPasteboard(name: .drag)
            if dragBoard.changeCount != dragCountAtMouseDown,
               dragBoard.types?.contains(.fileURL) == true {
                isDraggingFile = true
                updatePoll()
            }
        case .leftMouseUp:
            isDraggingFile = false
        default:
            break
        }
        pointerMoved()
    }

    // MARK: Pointer

    private func pointerMoved() {
        let isButtonDown = NSEvent.pressedMouseButtons & 1 != 0
        if !isButtonDown { isDraggingFile = false }

        var area = model.layout.hitRect(screenFrame: screenFrame, notch: model.notch)
        // The notch is a small target, so open before a dragged file is on it.
        if isDraggingFile { area = area.insetBy(dx: -50, dy: -30) }
        let isOver = (model.isVisible || isDraggingFile) && area.contains(NSEvent.mouseLocation)
        if panel.ignoresMouseEvents == isOver { panel.ignoresMouseEvents = !isOver }

        // Stay open while a file is dragged out of the shelf.
        let inside = isOver || (isPointerInside && isButtonDown && !isDraggingFile)
        if inside != isPointerInside {
            isPointerInside = inside
            scheduleHover(inside)
        }
        updatePoll()
    }

    private func scheduleHover(_ inside: Bool) {
        hoverTask?.cancel()
        let isDrop = inside && isDraggingFile
        if isDrop {
            open(on: .shelf)
            return
        }
        hoverTask = Task { [weak self] in
            try? await Task.sleep(for: inside ? Self.expandDelay : Self.collapseDelay)
            guard !Task.isCancelled, let self else { return }
            if inside {
                if !self.model.isExpanded { self.open(on: .home) }
            } else if !self.panel.isKeyWindow {
                // While the note has the keyboard, stay open.
                self.close()
            }
        }
    }

    private func open(on tab: IslandTab) {
        if !model.isExpanded {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
        model.expand(on: tab)
    }

    private func close() {
        guard model.isExpanded else { return }
        model.collapse()
        if panel.isKeyWindow {
            // Gives the keyboard back to the app the user was in.
            panel.orderOut(nil)
            panel.orderFrontRegardless()
        }
    }

    @objc private func panelLostKeyboard(_ notification: Notification) {
        if !isPointerInside { close() }
    }

    /// While the panel accepts the mouse, movement over its transparent part
    /// reaches no monitor reliably, and a drag may send few events, so check
    /// the position directly.
    private func updatePoll() {
        let isNeeded = isPointerInside || isDraggingFile
        guard isNeeded != (poll != nil) else { return }
        poll?.invalidate()
        poll = nil
        guard isNeeded else { return }
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        }
        timer.tolerance = 0.02
        RunLoop.main.add(timer, forMode: .common)
        poll = timer
    }
}
