import CoreAudio
import Foundation

/// Mutes the Mac's current microphone for all apps. Uses its mute switch, or
/// sets its level to zero if it has none. Needs no permission, because
/// nothing is recorded.
enum Microphone {
    private static let savedLevelKey = "microphoneLevel"
    private static let mute = AudioProperty.address(kAudioDevicePropertyMute, scope: kAudioDevicePropertyScopeInput)
    private static let level = AudioProperty.address(kAudioDevicePropertyVolumeScalar, scope: kAudioDevicePropertyScopeInput)

    /// nil when there is no microphone, or it can't be muted.
    static var isMuted: Bool? {
        guard let device = AudioProperty.defaultDevice(kAudioHardwarePropertyDefaultInputDevice) else { return nil }
        if AudioProperty.canWrite(mute, of: device) {
            return AudioProperty.readNumber(mute, of: device).map { $0 != 0 }
        }
        guard AudioProperty.canWrite(level, of: device) else { return nil }
        return AudioProperty.readLevel(level, of: device).map { $0 == 0 }
    }

    static func setMuted(_ muted: Bool) {
        guard let device = AudioProperty.defaultDevice(kAudioHardwarePropertyDefaultInputDevice) else { return }
        if AudioProperty.canWrite(mute, of: device) {
            _ = AudioProperty.write(UInt32(muted ? 1 : 0), to: mute, of: device)
            return
        }
        if muted {
            if let current = AudioProperty.readLevel(level, of: device), current > 0 {
                UserDefaults.standard.set(current, forKey: savedLevelKey)
            }
            _ = AudioProperty.write(Float32(0), to: level, of: device)
        } else {
            let saved = UserDefaults.standard.float(forKey: savedLevelKey)
            _ = AudioProperty.write(saved > 0 ? saved : Float32(0.7), to: level, of: device)
        }
    }
}
