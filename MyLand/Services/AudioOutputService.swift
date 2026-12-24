import CoreAudio
import Foundation

/// Notices headphones by watching where the Mac sends its sound. This needs
/// no Bluetooth permission and covers wired headphones too.
@MainActor
final class AudioOutputService {
    var onAlert: ((IslandAlert) -> Void)?
    private var current: AudioOutput?

    func start() {
        current = Self.readOutput()
        var address = AudioProperty.address(kAudioHardwarePropertyDefaultOutputDevice)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, DispatchQueue.main) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.outputChanged() }
        }
    }

    private func outputChanged() {
        guard let new = Self.readOutput() else { return }
        let alert = AudioOutput.alert(from: current, to: new)
        current = new
        if let alert { onAlert?(alert) }
    }

    private static func readOutput() -> AudioOutput? {
        guard let device = AudioProperty.defaultDevice(kAudioHardwarePropertyDefaultOutputDevice) else { return nil }
        let transport = AudioProperty.readNumber(AudioProperty.address(kAudioDevicePropertyTransportType), of: device)
        let source = AudioProperty.readNumber(AudioProperty.address(kAudioDevicePropertyDataSource,
                                                                    scope: kAudioDevicePropertyScopeOutput), of: device)
        let isBluetooth = transport == kAudioDeviceTransportTypeBluetooth
            || transport == kAudioDeviceTransportTypeBluetoothLE
        // 'hdpn' is the headphone socket.
        let isWired = transport == kAudioDeviceTransportTypeBuiltIn && source == 0x6864_706E
        return AudioOutput(name: name(of: device) ?? "Headphones", isHeadphones: isBluetooth || isWired)
    }

    private static func name(of device: AudioObjectID) -> String? {
        var address = AudioProperty.address(kAudioObjectPropertyName)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }
}
