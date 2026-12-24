import AppKit
import Observation

/// Remembers copied text while the user has it switched on. The history is
/// kept in memory only and is gone when the app quits.
@MainActor
@Observable
final class ClipboardService {
    private static let key = "clipboardHistoryEnabled"

    private(set) var isEnabled = false
    private(set) var history = ClipboardHistory()
    @ObservationIgnored private var poll: Timer?
    @ObservationIgnored private var lastChange = 0

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        // Nobody copies while the display is off.
        center.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.stopPolling() }
        }
        center.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.startPolling() }
        }
        if UserDefaults.standard.bool(forKey: Self.key) { setEnabled(true) }
    }

    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.key)
        guard enabled else {
            stopPolling()
            history = ClipboardHistory()
            return
        }
        // Start with the next copy, not with what is there already.
        lastChange = NSPasteboard.general.changeCount
        startPolling()
    }

    private func stopPolling() {
        poll?.invalidate()
        poll = nil
    }

    /// macOS sends no notification for a copy, so check a counter.
    private func startPolling() {
        stopPolling()
        guard isEnabled else { return }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
        // Lets macOS combine this with other work instead of waking up for it.
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        poll = timer
    }

    /// Also called when the island opens, so the list is never behind.
    func check() {
        guard isEnabled else { return }
        let pasteboard = NSPasteboard.general
        guard pasteboard.changeCount != lastChange else { return }
        lastChange = pasteboard.changeCount
        let types = (pasteboard.types ?? []).map(\.rawValue)
        guard !ClipboardHistory.isPrivate(types: types),
              let text = pasteboard.string(forType: .string) else { return }
        history.add(text)
    }

    func copy(_ item: ClipboardHistory.Item) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(item.text, forType: .string)
        lastChange = pasteboard.changeCount
    }

    func remove(_ item: ClipboardHistory.Item) { history.remove(id: item.id) }
    func clear() { history = ClipboardHistory() }
}
