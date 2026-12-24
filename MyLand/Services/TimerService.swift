import AppKit
import Observation

@MainActor
@Observable
final class TimerService {
    private(set) var countdown: Countdown?
    /// Set while a focus session runs; `countdown` is its current part.
    private(set) var focus: FocusSession?
    @ObservationIgnored var onFinish: ((IslandAlert) -> Void)?
    /// Fires once, at the end. Nothing runs in between.
    @ObservationIgnored private var alarm: Timer?

    init() {
        // An alarm doesn't count the time the Mac was asleep, so set it again.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.setAlarm() }
        }
    }

    func start(minutes: Int) {
        focus = nil
        run(minutes: minutes)
    }

    func startFocus() {
        run(FocusSession())
    }

    /// Goes to the next round or break right away.
    func skipFocusPart() {
        guard let focus else { return }
        if let next = focus.next() { run(next) } else { cancel() }
    }

    func togglePause() {
        countdown?.togglePause(now: Date())
        setAlarm()
    }

    func cancel() {
        countdown = nil
        focus = nil
        setAlarm()
    }

    private func run(_ session: FocusSession) {
        focus = session
        run(minutes: session.minutes)
    }

    private func run(minutes: Int) {
        countdown = Countdown(duration: TimeInterval(minutes * 60), now: Date())
        setAlarm()
    }

    private func setAlarm() {
        alarm?.invalidate()
        alarm = nil
        guard let countdown, !countdown.isPaused else { return }
        let remaining = countdown.remaining(at: Date())
        let timer = Timer(timeInterval: max(0.01, remaining), repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.alarmFired() }
        }
        timer.tolerance = 0.2
        // .common keeps it on time while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
        alarm = timer
    }

    private func alarmFired() {
        guard let countdown else { return }
        guard countdown.isFinished(at: Date()) else {
            setAlarm()
            return
        }
        guard let focus else {
            cancel()
            onFinish?(.timerDone)
            return
        }
        let next = focus.next()
        if let next { run(next) } else { cancel() }
        onFinish?(FocusSession.alert(for: next))
    }
}
