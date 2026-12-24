import Foundation

enum MusicPlayer: String, CaseIterable {
    case appleMusic = "com.apple.Music"
    case spotify = "com.spotify.client"

    var bundleID: String { rawValue }

    var displayName: String {
        switch self {
        case .appleMusic: return "Music"
        case .spotify: return "Spotify"
        }
    }

    /// Broadcast by the player itself on every play, pause and track change.
    /// Neither app documents this, so a future update could stop it.
    var notificationName: String {
        switch self {
        case .appleMusic: return "com.apple.Music.playerInfo"
        case .spotify: return "com.spotify.client.PlaybackStateChanged"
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
    /// In seconds. Spotify sends it along, Music doesn't.
    var reportedPosition: TimeInterval?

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
        let milliseconds = (userInfo[player == .spotify ? "Duration" : "Total Time"] as? NSNumber)?.doubleValue
        self.init(player: player,
                  title: title,
                  artist: userInfo["Artist"] as? String ?? "",
                  isPlaying: state == "Playing",
                  duration: milliseconds.flatMap { $0 > 0 ? $0 / 1000 : nil })
        reportedPosition = (userInfo["Playback Position"] as? NSNumber)?.doubleValue
    }

    /// Decides what to show after `player` sends an update.
    static func merge(current: NowPlaying?, player: MusicPlayer, update: NowPlaying?) -> NowPlaying? {
        guard let current, current.player != player else { return update }
        // Another player is on show: replace it only with something playing.
        if let update, update.isPlaying { return update }
        return current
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
    var artworkURL: URL?
    var title: String
    var artist: String

    /// One line per value: state, position and duration in milliseconds,
    /// artwork address, title, artist. An unavailable value is an empty line.
    init?(parsing output: String) {
        let lines = output.components(separatedBy: "\n")
        guard lines.count >= 6, ["playing", "paused"].contains(lines[0]) else { return nil }
        isPlaying = lines[0] == "playing"
        position = Double(lines[1]).map { $0 / 1000 }
        duration = Double(lines[2]).flatMap { $0 > 0 ? $0 / 1000 : nil }
        artworkURL = URL(string: lines[3]).flatMap { $0.scheme == "https" ? $0 : nil }
        title = lines[4]
        artist = lines[5]
    }

    /// Whole milliseconds avoid decimal commas on, for example, German Macs.
    /// Every value has its own `try`, because on some macOS versions Music
    /// refuses questions about the track but still tells the position.
    static func script(for player: MusicPlayer) -> String {
        let durationInMilliseconds = player == .spotify
            ? "duration of current track"
            : "((duration of current track) * 1000)"
        let artwork = player == .spotify ? "try\nset theArtwork to artwork url of current track\nend try" : ""
        return """
        set {theState, thePosition, theDuration, theArtwork, theTitle, theArtist} to {"stopped", "", "", "", "", ""}
        tell application id "\(player.bundleID)"
        if player state is playing then set theState to "playing"
        if player state is paused then set theState to "paused"
        try
        set thePosition to (((player position) * 1000) as integer) as text
        end try
        try
        set theDuration to (\(durationInMilliseconds) as integer) as text
        end try
        \(artwork)
        try
        set theTitle to name of current track
        end try
        try
        set theArtist to artist of current track
        end try
        end tell
        return theState & linefeed & thePosition & linefeed & theDuration & linefeed & theArtwork & linefeed & theTitle & linefeed & theArtist
        """
    }
}
