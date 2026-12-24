import Foundation

/// Where the Mac's sound goes.
struct AudioOutput: Equatable {
    var name: String
    var isHeadphones: Bool

    /// The alert when the sound output changes, if headphones are involved.
    static func alert(from old: AudioOutput?, to new: AudioOutput) -> IslandAlert? {
        guard let old, old != new else { return nil }
        if new.isHeadphones { return .headphones(name: new.name, isConnected: true) }
        if old.isHeadphones { return .headphones(name: old.name, isConnected: false) }
        return nil
    }

    /// macOS doesn't tell apps the model, so guess from the name.
    static func symbol(for name: String) -> String {
        let name = name.lowercased()
        if name.contains("airpods max") { return "airpodsmax" }
        if name.contains("airpods pro") { return "airpodspro" }
        if name.contains("airpods") { return "airpods" }
        if name.contains("beats") { return "beats.headphones" }
        return "headphones"
    }
}
