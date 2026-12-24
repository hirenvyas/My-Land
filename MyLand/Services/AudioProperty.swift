import CoreAudio

/// Reads and writes single values of Core Audio devices.
enum AudioProperty {
    static func address(_ selector: AudioObjectPropertySelector,
                        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    static func readNumber(_ address: AudioObjectPropertyAddress, of object: AudioObjectID) -> UInt32? {
        var address = address
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    static func readLevel(_ address: AudioObjectPropertyAddress, of object: AudioObjectID) -> Float32? {
        var address = address
        var value: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    static func write(_ number: UInt32, to address: AudioObjectPropertyAddress, of object: AudioObjectID) -> Bool {
        var address = address
        var value = number
        return AudioObjectSetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &value) == noErr
    }

    static func write(_ level: Float32, to address: AudioObjectPropertyAddress, of object: AudioObjectID) -> Bool {
        var address = address
        var value = level
        return AudioObjectSetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &value) == noErr
    }

    static func canWrite(_ address: AudioObjectPropertyAddress, of object: AudioObjectID) -> Bool {
        var address = address
        var settable: DarwinBoolean = false
        return AudioObjectHasProperty(object, &address)
            && AudioObjectIsPropertySettable(object, &address, &settable) == noErr
            && settable.boolValue
    }

    /// The Mac's current output or input device.
    static func defaultDevice(_ selector: AudioObjectPropertySelector) -> AudioObjectID? {
        guard let device = readNumber(address(selector), of: AudioObjectID(kAudioObjectSystemObject)),
              device != kAudioObjectUnknown else { return nil }
        return device
    }
}
