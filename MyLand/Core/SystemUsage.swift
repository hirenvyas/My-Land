import Foundation

/// Processor time counters since the Mac started.
struct CPUTicks: Equatable {
    var busy: UInt64
    var idle: UInt64

    /// The busy share, 0 to 1, between two readings.
    static func usage(from old: CPUTicks, to new: CPUTicks) -> Double? {
        // The system's counters wrap around; skip that one reading.
        guard new.busy >= old.busy, new.idle >= old.idle else { return nil }
        let busy = Double(new.busy - old.busy), idle = Double(new.idle - old.idle)
        return busy + idle > 0 ? busy / (busy + idle) : nil
    }
}

/// The latest readings for a small graph, oldest first.
struct UsageHistory: Equatable {
    static let limit = 40
    private(set) var values: [Double] = []
    var latest: Double? { values.last }

    mutating func add(_ value: Double) {
        values.append(min(1, max(0, value)))
        values = Array(values.suffix(Self.limit))
    }
}
