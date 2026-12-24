import Foundation

/// Rounds of work with a break between them. Ends after the last round.
struct FocusSession: Equatable {
    static let rounds = 4
    static let workMinutes = 25
    static let breakMinutes = 5

    private(set) var round = 1
    private(set) var isBreak = false

    var minutes: Int { isBreak ? Self.breakMinutes : Self.workMinutes }

    var title: String { isBreak ? "Break" : "Focus, round \(round) of \(Self.rounds)" }

    var nextStep: String {
        if isBreak { return "Next: round \(round + 1) of \(Self.rounds)" }
        return round < Self.rounds ? "Next: \(Self.breakMinutes) minute break" : "Last round"
    }

    /// The part after this one, or nil when the session is over.
    func next() -> FocusSession? {
        var next = self
        if isBreak {
            next.isBreak = false
            next.round += 1
        } else {
            guard round < Self.rounds else { return nil }
            next.isBreak = true
        }
        return next
    }

    /// The alert to show when `next` begins.
    static func alert(for next: FocusSession?) -> IslandAlert {
        guard let next else { return .focusDone }
        return next.isBreak ? .focusBreak(minutes: next.minutes) : .focusWork(round: next.round)
    }
}
