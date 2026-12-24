import XCTest

final class CoreTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)
    private let notch = NotchMetrics(width: 200, height: 32, hasNotch: true)

    // MARK: Presentation

    func testPriorityOrder() {
        func resolve(_ expanded: Bool, _ alert: IslandAlert?, _ timer: Bool, _ music: Bool) -> IslandPresentation {
            .resolve(isExpanded: expanded, alert: alert, hasTimer: timer, isMusicPlaying: music)
        }
        XCTAssertEqual(resolve(true, .timerDone, true, true), .expanded)
        XCTAssertEqual(resolve(false, .timerDone, true, true), .alert(.timerDone))
        XCTAssertEqual(resolve(false, nil, true, true), .compactBoth)
        XCTAssertEqual(resolve(false, nil, true, false), .compactTimer)
        XCTAssertEqual(resolve(false, nil, false, true), .compactMusic)
        XCTAssertEqual(resolve(false, nil, false, false), .idle)
    }

    // MARK: Layout

    func testMeasuresNotch() {
        XCTAssertEqual(NotchMetrics.measure(leftAreaMaxX: 656, rightAreaMinX: 856, safeAreaTop: 32), notch)
    }

    func testScreenWithoutNotchFloats() {
        XCTAssertEqual(NotchMetrics.measure(leftAreaMaxX: nil, rightAreaMinX: nil, safeAreaTop: 0), .floating)
    }

    func testIdleMatchesNotchExactly() {
        let layout = IslandLayout.make(for: .idle, notch: notch, tab: .home, home: HomeContent())
        XCTAssertEqual(layout.width, 200)
        XCTAssertEqual(layout.height, 32)
        XCTAssertEqual(layout.flare, 0)
    }

    func testEveryLayoutFitsTheWindowWithRoomForBounce() {
        let states: [IslandPresentation] = [.idle, .compactTimer, .compactMusic, .compactBoth, .alert(.timerDone), .expanded]
        for metrics in [notch, .floating, NotchMetrics(width: 230, height: 44, hasNotch: true)] {
            for state in states {
                for tab in IslandTab.allCases {
                    let layout = IslandLayout.make(for: state, notch: metrics, tab: tab, home: HomeContent(hasMusic: true, hasFocus: true, drawer: .timer))
                    XCTAssertLessThan((layout.width + layout.flare * 2) * 1.1, IslandLayout.windowSize.width)
                    XCTAssertLessThan((layout.height + metrics.topOffset) * 1.1, IslandLayout.windowSize.height)
                }
            }
        }
    }

    func testTabButtonsFitBesideTheNotch() {
        let layout = IslandLayout.make(for: .expanded, notch: notch, tab: .home, home: HomeContent())
        let buttons = CGFloat(IslandTab.allCases.count) * 25 + 14
        XCTAssertLessThanOrEqual(buttons, (layout.width - notch.width) / 2)
    }

    func testHitRectIsCentredAndIncludesTopEdge() {
        // A second display to the left puts the screen origin off zero.
        let screen = CGRect(x: -1512, y: 100, width: 1512, height: 982)
        let rect = IslandLayout.make(for: .idle, notch: notch, tab: .home, home: HomeContent())
            .hitRect(screenFrame: screen, notch: notch)
        XCTAssertEqual(rect.midX, screen.midX)
        XCTAssertTrue(rect.contains(CGPoint(x: screen.midX, y: screen.maxY)))
        XCTAssertFalse(rect.contains(CGPoint(x: screen.midX, y: screen.maxY - 33)))
        XCTAssertFalse(rect.contains(CGPoint(x: screen.midX + 101, y: screen.maxY)))
    }

    func testHomeHeights() {
        XCTAssertEqual(HomeContent().height, 40 + 8 + 36, "Without music, timer and actions are both open")
        XCTAssertEqual(HomeContent(hasMusic: true).height, 100)
        XCTAssertEqual(HomeContent(hasMusic: true, drawer: .timer).height, 100 + 8 + 40)
        XCTAssertEqual(HomeContent(hasMusic: true, hasFocus: true, drawer: .timer).height, 100 + 8 + 92)
        XCTAssertEqual(HomeContent(hasMusic: true, hasFocus: true, drawer: .actions).height, 100 + 8 + 36)
    }

    func testBubbleBelongsToTheHitArea() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let layout = IslandLayout.make(for: .compactBoth, notch: notch, tab: .home, home: HomeContent(hasMusic: true))
        let rect = layout.hitRect(screenFrame: screen, notch: notch)
        XCTAssertEqual(layout.bubble, notch.height)
        XCTAssertEqual(rect.minX, screen.midX - 140)
        XCTAssertEqual(rect.maxX, screen.midX + 140 + 6 + 6 + 32)
        XCTAssertLessThan(rect.maxX - screen.midX, IslandLayout.windowSize.width / 2)
    }

    // MARK: Focus

    func testFocusSessionRunsFourRoundsWithBreaksBetween() {
        var steps: [String] = []
        var session: FocusSession? = FocusSession()
        while let current = session {
            steps.append(current.isBreak ? "break \(current.minutes)" : "\(current.round): \(current.minutes)")
            session = current.next()
        }
        XCTAssertEqual(steps, ["1: 25", "break 5", "2: 25", "break 5", "3: 25", "break 5", "4: 25"])
    }

    func testFocusAlerts() {
        let work = FocusSession()
        XCTAssertEqual(FocusSession.alert(for: work.next()), .focusBreak(minutes: 5))
        XCTAssertEqual(FocusSession.alert(for: work.next()?.next()), .focusWork(round: 2))
        XCTAssertEqual(FocusSession.alert(for: nil), .focusDone)
        XCTAssertEqual(work.next()?.nextStep, "Next: round 2 of 4")
    }

    // MARK: Cover glow

    /// White text needs a contrast of 4.5 to 1, even on a white cover.
    func testWhiteTextIsReadableOnAnyCover() {
        for brightness in stride(from: 0.0, through: 1.0, by: 0.1) {
            let shade = brightness * (1 - CoverGlow.dimming(brightness: brightness))
            let luminance = shade <= 0.04045 ? shade / 12.92 : pow((shade + 0.055) / 1.055, 2.4)
            XCTAssertGreaterThan(1.05 / (luminance + 0.05), 4.5)
        }
    }

    // MARK: Countdown

    func testCountdownRunsAndFinishes() {
        let countdown = Countdown(duration: 60, now: start)
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(15)), 45)
        XCTAssertEqual(countdown.fractionLeft(at: start.addingTimeInterval(15)), 0.75)
        XCTAssertFalse(countdown.isFinished(at: start.addingTimeInterval(59)))
        XCTAssertTrue(countdown.isFinished(at: start.addingTimeInterval(600)))
    }

    func testPauseKeepsRemainingTime() {
        var countdown = Countdown(duration: 60, now: start)
        countdown.togglePause(now: start.addingTimeInterval(20))
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(500)), 40)
        XCTAssertFalse(countdown.isFinished(at: start.addingTimeInterval(500)))
        countdown.togglePause(now: start.addingTimeInterval(500))
        XCTAssertEqual(countdown.remaining(at: start.addingTimeInterval(510)), 30)
    }

    func testDigitsChangeOnWholeSecondsFromTheStart() {
        var countdown = Countdown(duration: 300, now: start)
        countdown.togglePause(now: start.addingTimeInterval(10.4))
        countdown.togglePause(now: start.addingTimeInterval(50))
        XCTAssertEqual(countdown.start.timeIntervalSince(start), 39.6, accuracy: 0.001)
        for second in 11...300 {
            let tick = countdown.start.addingTimeInterval(Double(second))
            XCTAssertEqual(Countdown.format(countdown.remaining(at: tick)),
                           Countdown.format(TimeInterval(300 - second)))
        }
    }

    func testLongTimersRedrawTheirRingLessOften() {
        XCTAssertEqual(Countdown(duration: 60, now: start).ringInterval, 1)
        XCTAssertEqual(Countdown(duration: 600, now: start).ringInterval, 5)
        XCTAssertEqual(Countdown(duration: 7200, now: start).ringInterval, 10)
    }

    func testFormat() {
        XCTAssertEqual(Countdown.format(300), "5:00")
        XCTAssertEqual(Countdown.format(0.4), "0:01")
        XCTAssertEqual(Countdown.format(0), "0:00")
        XCTAssertEqual(Countdown.format(3723), "1:02:03")
    }

    // MARK: Music

    private func track(_ player: MusicPlayer, _ state: String, _ name: String? = "Song") -> NowPlaying? {
        var info: [AnyHashable: Any] = ["Player State": state, "Artist": "Band"]
        info["Name"] = name
        return NowPlaying(player: player, userInfo: info)
    }

    func testReadsPlayerNotification() {
        XCTAssertEqual(MusicPlayer(notificationName: "com.apple.Music.playerInfo"), .appleMusic)
        XCTAssertNil(MusicPlayer(notificationName: "something.else"))
        XCTAssertEqual(track(.spotify, "Playing")?.isPlaying, true)
        XCTAssertEqual(track(.spotify, "Paused")?.isPlaying, false)
        XCTAssertNil(track(.spotify, "Stopped"))
        XCTAssertNil(track(.spotify, "Playing", nil))
    }

    func testPausedPlayerDoesNotReplaceAnother() {
        let music = track(.appleMusic, "Playing")
        let merge = NowPlaying.merge
        XCTAssertEqual(merge(music, .spotify, track(.spotify, "Paused")), music)
        XCTAssertEqual(merge(music, .spotify, nil), music)
        XCTAssertEqual(merge(music, .spotify, track(.spotify, "Playing"))?.player, .spotify)
        XCTAssertNil(merge(music, .appleMusic, nil))
    }

    // MARK: Battery

    func testBatteryAlerts() {
        func alert(_ old: BatteryStatus?, _ percent: Int, _ plugged: Bool) -> IslandAlert? {
            BatteryStatus.alert(from: old, to: BatteryStatus(percent: percent, isPluggedIn: plugged))
        }
        let onBattery = BatteryStatus(percent: 21, isPluggedIn: false)
        XCTAssertNil(alert(nil, 50, true), "No alert when the app starts")
        XCTAssertEqual(alert(onBattery, 21, true), .charging(percent: 21))
        XCTAssertEqual(alert(onBattery, 20, false), .lowBattery(percent: 20))
        XCTAssertNil(alert(BatteryStatus(percent: 20, isPluggedIn: false), 19, false), "Alerts once per level")
        XCTAssertEqual(alert(BatteryStatus(percent: 80, isPluggedIn: true), 80, false), .unplugged(percent: 80))
    }

    // MARK: Playback position

    func testReadsDurationInMilliseconds() {
        let spotify = NowPlaying(player: .spotify, userInfo: ["Player State": "Playing", "Name": "A", "Duration": 201_500])
        XCTAssertEqual(spotify?.duration, 201.5)
        let music = NowPlaying(player: .appleMusic, userInfo: ["Player State": "Playing", "Name": "A", "Total Time": 60_000])
        XCTAssertEqual(music?.duration, 60)
        XCTAssertNil(track(.spotify, "Playing")?.duration)
    }

    func testReadsPositionThatSpotifySends() {
        let spotify = NowPlaying(player: .spotify,
                                 userInfo: ["Player State": "Playing", "Name": "A", "Playback Position": 42.5])
        XCTAssertEqual(spotify?.reportedPosition, 42.5)
        XCTAssertNil(track(.appleMusic, "Playing")?.reportedPosition)
    }

    func testClockIsCheckedAgainOnlyWhenOld() {
        let clock = PlaybackClock(position: 50, measuredAt: start, isRunning: true)
        XCTAssertFalse(clock.needsCheck(at: start.addingTimeInterval(20)))
        XCTAssertTrue(clock.needsCheck(at: start.addingTimeInterval(31)))
    }

    func testClockCountsOnlyWhilePlayingAndStopsAtTheEnd() {
        var clock = PlaybackClock(position: 50, measuredAt: start, isRunning: true)
        XCTAssertEqual(clock.position(at: start.addingTimeInterval(5), duration: 60), 55)
        XCTAssertEqual(clock.position(at: start.addingTimeInterval(500), duration: 60), 60)
        clock.isRunning = false
        XCTAssertEqual(clock.position(at: start.addingTimeInterval(5), duration: 60), 50)
    }

    func testParsesPlayerAnswer() {
        let full = PlayerSnapshot(parsing: "playing\n12500\n201000\nhttps://i.scdn.co/image/x\nSong\nBand")
        XCTAssertEqual(full?.isPlaying, true)
        XCTAssertEqual(full?.position, 12.5)
        XCTAssertEqual(full?.duration, 201)
        XCTAssertEqual(full?.artworkURL?.host, "i.scdn.co")
        XCTAssertEqual(full?.title, "Song")
        XCTAssertEqual(full?.artist, "Band")

        let partial = PlayerSnapshot(parsing: "paused\n9000\n\n\n\n")
        XCTAssertEqual(partial?.position, 9)
        XCTAssertNil(partial?.duration)
        XCTAssertNil(partial?.artworkURL)
        XCTAssertNil(PlayerSnapshot(parsing: "stopped\n\n\n\n\n"))
        XCTAssertNil(PlayerSnapshot(parsing: ""))
        XCTAssertNil(PlayerSnapshot(parsing: "playing\n1\n1\nfile:///etc/passwd\nA\nB")?.artworkURL)
    }

    // MARK: Clipboard

    func testClipboardKeepsNewestFirstWithoutRepeats() {
        var history = ClipboardHistory()
        ["a", "b", "a", "  \n"].forEach { history.add($0) }
        XCTAssertEqual(history.items.map(\.text), ["a", "b"])
        (0..<50).forEach { history.add("\($0)") }
        XCTAssertEqual(history.items.count, ClipboardHistory.limit)
        XCTAssertEqual(history.items.first?.text, "49")
        history.remove(id: history.items[0].id)
        XCTAssertEqual(history.items.first?.text, "48")
    }

    func testClipboardSkipsPasswords() {
        XCTAssertTrue(ClipboardHistory.isPrivate(types: ["public.utf8-plain-text", "org.nspasteboard.ConcealedType"]))
        XCTAssertFalse(ClipboardHistory.isPrivate(types: ["public.utf8-plain-text"]))
    }

    // MARK: Shelf

    func testShelfKeepsFilesOnce() {
        var shelf = ShelfList()
        let a = URL(fileURLWithPath: "/tmp/a.txt"), b = URL(fileURLWithPath: "/tmp/b.txt")
        XCTAssertTrue(shelf.add([a, b]))
        XCTAssertFalse(shelf.add([a, URL(string: "https://example.com")!]))
        XCTAssertEqual(shelf.files, [b, a])
        shelf.prune { $0 == a }
        XCTAssertEqual(shelf.files, [a])
        shelf.remove(a)
        XCTAssertTrue(shelf.files.isEmpty)
    }

    // MARK: System

    func testCPUUsage() {
        let old = CPUTicks(busy: 100, idle: 100)
        XCTAssertEqual(CPUTicks.usage(from: old, to: CPUTicks(busy: 125, idle: 175)), 0.25)
        XCTAssertNil(CPUTicks.usage(from: old, to: old))
        XCTAssertNil(CPUTicks.usage(from: old, to: CPUTicks(busy: 5, idle: 200)), "Counter wrapped around")
    }

    func testUsageHistoryIsLimited() {
        var history = UsageHistory()
        (0..<100).forEach { _ in history.add(2) }
        XCTAssertEqual(history.values.count, UsageHistory.limit)
        XCTAssertEqual(history.latest, 1)
    }

    // MARK: Headphones

    func testHeadphoneAlerts() {
        let speakers = AudioOutput(name: "MacBook Pro Speakers", isHeadphones: false)
        let monitor = AudioOutput(name: "Display", isHeadphones: false)
        let airPods = AudioOutput(name: "Sam's AirPods Pro", isHeadphones: true)
        XCTAssertNil(AudioOutput.alert(from: nil, to: airPods), "No alert when the app starts")
        XCTAssertEqual(AudioOutput.alert(from: speakers, to: airPods), .headphones(name: airPods.name, isConnected: true))
        XCTAssertEqual(AudioOutput.alert(from: airPods, to: speakers), .headphones(name: airPods.name, isConnected: false))
        XCTAssertNil(AudioOutput.alert(from: speakers, to: monitor))
        XCTAssertNil(AudioOutput.alert(from: airPods, to: airPods))
    }

    func testHeadphoneSymbols() {
        XCTAssertEqual(AudioOutput.symbol(for: "Sam's AirPods Pro"), "airpodspro")
        XCTAssertEqual(AudioOutput.symbol(for: "AirPods Max"), "airpodsmax")
        XCTAssertEqual(AudioOutput.symbol(for: "WH-1000XM5"), "headphones")
    }
}
