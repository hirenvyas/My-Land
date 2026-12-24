import AppKit
import Observation

/// Joins the activities and decides what the island shows.
@MainActor
@Observable
final class IslandModel {
    let timer = TimerService()
    let battery = BatteryService()
    let music = MusicService()
    let shelf = ShelfService()
    let clipboard = ClipboardService()
    let note = NoteService()
    let system = SystemService()
    let actions = QuickActionService()
    @ObservationIgnored let audio = AudioOutputService()

    var notch: NotchMetrics = .floating
    var tab: IslandTab = .home { didSet { updateSystem() } }
    var isDropTarget = false
    /// Open part of Home while music shows.
    var homeDrawer: HomeContent.Drawer?
    private(set) var isExpanded = false { didSet { updateSystem() } }
    private(set) var alert: IslandAlert?
    @ObservationIgnored private var alertTask: Task<Void, Never>?

    var presentation: IslandPresentation {
        IslandPresentation.resolve(isExpanded: isExpanded,
                                   alert: alert,
                                   hasTimer: timer.countdown != nil,
                                   isMusicPlaying: music.nowPlaying?.isPlaying ?? false)
    }

    var home: HomeContent {
        HomeContent(hasMusic: music.nowPlaying != nil, hasFocus: timer.focus != nil, drawer: homeDrawer)
    }

    var layout: IslandLayout {
        IslandLayout.make(for: presentation, notch: notch, tab: tab, home: home)
    }

    /// Without a notch to blend into, an idle island is hidden.
    var isVisible: Bool { notch.hasNotch || presentation != .idle }

    func start() {
        battery.onAlert = { [weak self] in self?.show($0) }
        audio.onAlert = { [weak self] in self?.show($0) }
        timer.onFinish = { [weak self] alert in
            NSSound(named: "Glass")?.play()
            self?.show(alert, seconds: 6)
        }
        actions.onScreenshot = { [weak self] file in
            guard let self else { return }
            _ = self.shelf.add([file])
            self.show(.screenshot)
        }
        battery.start()
        audio.start()
        music.start()
        shelf.start()
        clipboard.start()
    }

    func expand(on tab: IslandTab) {
        self.tab = tab
        guard !isExpanded else { return }
        homeDrawer = nil
        music.refreshIfOld()
        clipboard.check()
        actions.refresh()
        isExpanded = true
    }

    func collapse() {
        isExpanded = false
    }

    /// Measures only while the page with the graphs is on screen.
    private func updateSystem() {
        system.setActive(isExpanded && tab == .system)
    }

    func takeScreenshot() {
        guard actions.canTakeScreenshot() else { return }
        collapse()
        actions.takeScreenshot()
    }

    func show(_ newAlert: IslandAlert, seconds: Double = 3) {
        alertTask?.cancel()
        alert = newAlert
        alertTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.alert = nil
        }
    }
}
