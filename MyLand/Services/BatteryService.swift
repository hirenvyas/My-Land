import Foundation
import IOKit.ps
import Observation

/// Watches the built-in battery with IOKit's public power source API.
/// Lives as long as the app, so the run loop source is never removed.
@MainActor
@Observable
final class BatteryService {
    private(set) var status: BatteryStatus?
    @ObservationIgnored var onAlert: ((IslandAlert) -> Void)?

    func start() {
        status = Self.readStatus()

        let context = Unmanaged.passUnretained(self).toOpaque()
        let callback: IOPowerSourceCallbackType = { context in
            guard let context else { return }
            let service = Unmanaged<BatteryService>.fromOpaque(context).takeUnretainedValue()
            // The source is on the main run loop, so this is the main thread.
            MainActor.assumeIsolated { service.refresh() }
        }
        guard let source = IOPSNotificationCreateRunLoopSource(callback, context)?.takeRetainedValue()
        else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), source, CFRunLoopMode.commonModes)
    }

    private func refresh() {
        guard let new = Self.readStatus() else { return }
        let alert = BatteryStatus.alert(from: status, to: new)
        status = new
        if let alert { onAlert?(alert) }
    }

    /// Returns nil on a Mac without a battery.
    private static func readStatus() -> BatteryStatus? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return nil }

        for source in sources {
            guard let details = IOPSGetPowerSourceDescription(info, source)?
                    .takeUnretainedValue() as? [String: Any],
                  details[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = details[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = details[kIOPSMaxCapacityKey] as? Int, maximum > 0
            else { continue }
            return BatteryStatus(
                percent: Int((Double(current) / Double(maximum) * 100).rounded()),
                isPluggedIn: details[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue)
        }
        return nil
    }
}
