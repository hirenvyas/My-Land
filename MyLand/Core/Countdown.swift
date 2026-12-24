import Foundation

/// A countdown that can be paused. It stores dates, not ticks, so it stays
/// right when the Mac sleeps or the app is busy.
struct Countdown: Equatable {
    enum State: Equatable {
        case running(end: Date)
        case paused(remaining: TimeInterval)
    }

    let duration: TimeInterval
    private(set) var state: State

    init(duration: TimeInterval, now: Date) {
        self.duration = duration
        state = .running(end: now.addingTimeInterval(duration))
    }

    /// When it would have started without pauses. Whole seconds counted from
    /// here are the moments the digits change.
    var start: Date {
        switch state {
        case .running(let end): return end.addingTimeInterval(-duration)
        case .paused: return .distantPast
        }
    }

    /// How often a small ring needs redrawing to look smooth.
    var ringInterval: TimeInterval { min(10, max(1, (duration / 120).rounded())) }

    var isPaused: Bool {
        if case .paused = state { return true }
        return false
    }

    func remaining(at now: Date) -> TimeInterval {
        switch state {
        case .running(let end): return max(0, end.timeIntervalSince(now))
        case .paused(let remaining): return remaining
        }
    }

    /// 1 at the start, 0 at the end.
    func fractionLeft(at now: Date) -> Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, remaining(at: now) / duration))
    }

    func isFinished(at now: Date) -> Bool {
        !isPaused && remaining(at: now) <= 0
    }

    mutating func togglePause(now: Date) {
        switch state {
        case .running: state = .paused(remaining: remaining(at: now))
        case .paused(let remaining): state = .running(end: now.addingTimeInterval(remaining))
        }
    }

    /// "4:05", or "1:02:03" from one hour up. Rounds up, so a new
    /// five-minute timer starts at 5:00 and 0:00 means finished. The small
    /// allowance keeps rounding errors from showing a second too much.
    static func format(_ interval: TimeInterval) -> String {
        let total = max(0, Int((interval - 0.05).rounded(.up)))
        let hours = total / 3600, minutes = total % 3600 / 60, seconds = total % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%d:%02d", minutes, seconds)
    }
}
