import SwiftUI

/// Redraws its content on whole seconds while something runs, and not at all
/// while it is paused.
struct Ticks<Content: View>: View {
    let isRunning: Bool
    let start: Date
    let interval: TimeInterval
    @ViewBuilder let content: (Date) -> Content

    var body: some View {
        if isRunning {
            TimelineView(.periodic(from: start, by: interval)) { context in
                content(context.date)
            }
        } else {
            content(Date())
        }
    }
}

extension Ticks {
    /// For the digits of a countdown, or with `interval` for its ring alone.
    init(_ countdown: Countdown, every interval: TimeInterval = 1,
         @ViewBuilder content: @escaping (Date) -> Content) {
        self.init(isRunning: !countdown.isPaused, start: countdown.start, interval: interval, content: content)
    }
}
