import Foundation

struct BatteryStatus: Equatable {
    var percent: Int
    var isPluggedIn: Bool

    static let lowLevels = [20, 10]

    /// The alert to show when the battery goes from `old` to `new`, if any.
    static func alert(from old: BatteryStatus?, to new: BatteryStatus) -> IslandAlert? {
        guard let old else { return nil }
        if new.isPluggedIn != old.isPluggedIn {
            return new.isPluggedIn ? .charging(percent: new.percent) : .unplugged(percent: new.percent)
        }
        if !new.isPluggedIn,
           lowLevels.contains(where: { old.percent > $0 && new.percent <= $0 }) {
            return .lowBattery(percent: new.percent)
        }
        return nil
    }
}
