import Foundation

enum CoverGlow {
    /// How much black to lay over the blurred cover, so that white text stays
    /// readable on a bright one. `brightness` is the cover's average, 0 to 1.
    static func dimming(brightness: Double) -> Double {
        0.3 + 0.45 * min(1, max(0, brightness))
    }
}
