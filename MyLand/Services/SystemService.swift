import Darwin
import Foundation
import Observation

/// Reads processor and memory use from the system's public counters, only
/// while the page that shows them is open.
@MainActor
@Observable
final class SystemService {
    private(set) var cpu = UsageHistory()
    private(set) var memory = UsageHistory()
    private(set) var memoryUsed: UInt64 = 0
    let memoryTotal = ProcessInfo.processInfo.physicalMemory

    @ObservationIgnored private var lastTicks: CPUTicks?
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private let host = mach_host_self()

    func setActive(_ active: Bool) {
        guard active != (ticker != nil) else { return }
        if active { start() } else { stop() }
    }

    private func start() {
        cpu = UsageHistory()
        memory = UsageHistory()
        lastTicks = nil
        sample()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sample() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
        // Processor use needs two readings, so take the second one soon.
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            if self?.ticker != nil { self?.sample() }
        }
    }

    private func stop() {
        ticker?.invalidate()
        ticker = nil
    }

    private func sample() {
        if let ticks = readTicks() {
            if let old = lastTicks, let usage = CPUTicks.usage(from: old, to: ticks) { cpu.add(usage) }
            lastTicks = ticks
        }
        if let used = readMemory() {
            memoryUsed = used
            memory.add(Double(used) / Double(memoryTotal))
        }
    }

    private func readTicks() -> CPUTicks? {
        var info = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        // Order: user, system, idle, nice.
        let ticks = info.cpu_ticks
        return CPUTicks(busy: UInt64(ticks.0) + UInt64(ticks.1) + UInt64(ticks.3), idle: UInt64(ticks.2))
    }

    /// App memory, wired memory and compressed memory, which is close to
    /// what Activity Monitor calls "Memory Used".
    private func readMemory() -> UInt64? {
        var info = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let app = UInt64(info.internal_page_count) - min(UInt64(info.purgeable_count), UInt64(info.internal_page_count))
        let pages = app + UInt64(info.wire_count) + UInt64(info.compressor_page_count)
        return pages * UInt64(getpagesize())
    }
}
