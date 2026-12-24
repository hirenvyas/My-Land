import Foundation

enum MusicPlayer: String, CaseIterable {
    case appleMusic = "com.apple.Music"

    var bundleID: String { rawValue }

    var displayName: String {
        switch self {
        case .appleMusic: return "Music"
        }
    }

    /// Broadcast by the player itself on every play, pause and track change.
    /// Apple doesn't document this, so a future update could stop it.
    var notificationName: String {
        switch self {
        case .appleMusic: return "com.apple.Music.playerInfo"
        }
    }

    init?(notificationName: String) {
        guard let match = Self.allCases.first(where: { $0.notificationName == notificationName })
        else { return nil }
        self = match
    }
}

struct NowPlaying: Equatable {
    var player: MusicPlayer
    var title: String
    var artist: String
    var isPlaying: Bool
    /// In seconds; nil when the player didn't say, such as for radio.
    var duration: TimeInterval?

    /// The same song gives the same key, playing or paused.
    var trackKey: String { [player.rawValue, title, artist].joined(separator: "\n") }

    init(player: MusicPlayer, title: String, artist: String, isPlaying: Bool, duration: TimeInterval?) {
        self.player = player
        self.title = title
        self.artist = artist
        self.isPlaying = isPlaying
        self.duration = duration
    }

    /// Returns nil when the player stopped or sent no track.
    init?(player: MusicPlayer, userInfo: [AnyHashable: Any]) {
        guard let state = userInfo["Player State"] as? String,
              state != "Stopped",
              let title = userInfo["Name"] as? String, !title.isEmpty
        else { return nil }
        let milliseconds = (userInfo["Total Time"] as? NSNumber)?.doubleValue
        self.init(player: player,
                  title: title,
                  artist: userInfo["Artist"] as? String ?? "",
                  isPlaying: state == "Playing",
                  duration: milliseconds.flatMap { $0 > 0 ? $0 / 1000 : nil })
    }
}

/// Where the song is. Players report this only now and then, so the time
/// in between is counted here.
struct PlaybackClock: Equatable {
    /// After this long, ask the player again when the island opens.
    static let trustedFor: TimeInterval = 30

    var position: TimeInterval
    var measuredAt: Date
    var isRunning: Bool

    func needsCheck(at now: Date) -> Bool {
        now.timeIntervalSince(measuredAt) > Self.trustedFor
    }

    func position(at now: Date, duration: TimeInterval) -> TimeInterval {
        let elapsed = isRunning ? now.timeIntervalSince(measuredAt) : 0
        return min(duration, max(0, position + elapsed))
    }
}

/// The player's answer to `script(for:)`.
struct PlayerSnapshot: Equatable {
    var isPlaying: Bool
    var position: TimeInterval?
    var duration: TimeInterval?
    var title: String
    var artist: String

    /// One line per value: state, position and duration in milliseconds,
    /// title, artist. An unavailable value is an empty line.
    init?(parsing output: String) {
        let lines = output.components(separatedBy: "\n")
        guard lines.count >= 5, ["playing", "paused"].contains(lines[0]) else { return nil }
        isPlaying = lines[0] == "playing"
        position = Double(lines[1]).map { $0 / 1000 }
        duration = Double(lines[2]).flatMap { $0 > 0 ? $0 / 1000 : nil }
        title = lines[3]
        artist = lines[4]
    }

    /// Whole milliseconds avoid decimal commas on, for example, German Macs.
    /// Every value has its own `try`, because on some macOS versions Music
    /// refuses questions about the track but still tells the position.
    static func script(for player: MusicPlayer) -> String {
        """
        set {theState, thePosition, theDuration, theTitle, theArtist} to {"stopped", "", "", "", ""}
        tell application id "\(player.bundleID)"
        if player state is playing then set theState to "playing"
        if player state is paused then set theState to "paused"
        try
        set thePosition to (((player position) * 1000) as integer) as text
        end try
        try
        set theDuration to (((duration of current track) * 1000) as integer) as text
        end try
        try
        set theTitle to name of current track
        end try
        try
        set theArtist to artist of current track
        end try
        end tell
        return theState & linefeed & thePosition & linefeed & theDuration & linefeed & theTitle & linefeed & theArtist
        """
    }
}
