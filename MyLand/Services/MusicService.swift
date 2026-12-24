import AppKit
import Observation

/// Follows Apple Music and Spotify through the notifications they broadcast,
/// and asks them for the position and cover with AppleScript.
/// macOS has no public way to read what any other app is playing.
@MainActor
@Observable
final class MusicService: NSObject {
    enum Command: String {
        case playPause = "playpause"
        case next = "next track"
        case previous = "previous track"
    }

    private(set) var nowPlaying: NowPlaying?
    /// nil until the player has told the position.
    private(set) var clock: PlaybackClock?
    private(set) var artwork: NSImage?
    /// The cover, blurred for the background.
    private(set) var glow: NSImage?
    private(set) var tint: NSColor?
    private(set) var artworkBrightness = 0.5
    /// True when macOS or the player refused the last button press.
    private(set) var controlFailed = false

    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var artworkTask: Task<Void, Never>?
    @ObservationIgnored private var artworkKey: String?
    @ObservationIgnored private var icons: [MusicPlayer: NSImage] = [:]

    func start() {
        for player in MusicPlayer.allCases {
            // .deliverImmediately matters: this app is never the active one,
            // and other notifications are held back until an app is active.
            DistributedNotificationCenter.default().addObserver(
                self,
                selector: #selector(playerChanged(_:)),
                name: Notification.Name(player.notificationName),
                object: nil,
                suspensionBehavior: .deliverImmediately)
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(appQuit(_:)),
            name: NSWorkspace.didTerminateApplicationNotification,
            object: nil)
        Task { await findCurrentTrack() }
    }

    /// Shows music that was already on when this app started.
    private func findCurrentTrack() async {
        for player in MusicPlayer.allCases where isRunning(player) {
            guard let output = await AppleScriptRunner.run(PlayerSnapshot.script(for: player)),
                  let snapshot = PlayerSnapshot(parsing: output),
                  !snapshot.title.isEmpty, nowPlaying == nil else { continue }
            nowPlaying = NowPlaying(player: player,
                                    title: snapshot.title,
                                    artist: snapshot.artist,
                                    isPlaying: snapshot.isPlaying,
                                    duration: snapshot.duration)
            apply(snapshot)
        }
    }

    @objc private func playerChanged(_ notification: Notification) {
        guard let player = MusicPlayer(notificationName: notification.name.rawValue) else { return }
        let update = NowPlaying(player: player, userInfo: notification.userInfo ?? [:])
        let previous = nowPlaying
        nowPlaying = NowPlaying.merge(current: previous, player: player, update: update)
        guard nowPlaying != previous || nowPlaying?.player == player else { return }
        if nowPlaying?.duration == nil, nowPlaying?.trackKey == previous?.trackKey {
            nowPlaying?.duration = previous?.duration
        }

        if nowPlaying?.trackKey != previous?.trackKey {
            clock = nil
            clearArtwork()
            setClock(to: nowPlaying?.reportedPosition)
            refresh()
        } else if let track = nowPlaying {
            // Asking the player means starting another program, so work the
            // position out here when the same song was paused or resumed.
            let counted = clock?.position(at: Date(), duration: track.duration ?? .infinity)
            setClock(to: track.reportedPosition ?? counted)
            // Neither paused nor resumed: the song may have started again.
            let mayHaveJumped = track.isPlaying == previous?.isPlaying && track.reportedPosition == nil
            if clock == nil || mayHaveJumped { refresh() }
        }
    }

    @objc private func appQuit(_ notification: Notification) {
        let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if let current = nowPlaying, app?.bundleIdentifier == current.player.bundleID {
            nowPlaying = nil
            clock = nil
            clearArtwork()
        }
    }

    private func setClock(to position: TimeInterval?) {
        guard let position, let track = nowPlaying else { return }
        clock = PlaybackClock(position: position, measuredAt: Date(), isRunning: track.isPlaying)
    }

    /// For when the island opens: the user may have jumped within the song.
    func refreshIfOld() {
        if clock?.needsCheck(at: Date()) ?? true { refresh() }
    }

    /// Asks the player for the position and, for a new song, the cover.
    private func refresh() {
        refreshTask?.cancel()
        guard let track = nowPlaying, isRunning(track.player) else { return }
        refreshTask = Task { [weak self] in
            // Ask once when several songs are skipped quickly.
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let output = await AppleScriptRunner.run(PlayerSnapshot.script(for: track.player))
            // The song may have changed while the player was answering.
            guard !Task.isCancelled, let self, self.nowPlaying?.trackKey == track.trackKey else { return }
            if let snapshot = output.flatMap(PlayerSnapshot.init(parsing:)) {
                self.apply(snapshot)
            } else {
                self.loadArtwork(spotifyURL: nil)
            }
        }
    }

    private func apply(_ snapshot: PlayerSnapshot) {
        if let position = snapshot.position {
            clock = PlaybackClock(position: position, measuredAt: Date(), isRunning: snapshot.isPlaying)
        }
        if nowPlaying?.duration == nil { nowPlaying?.duration = snapshot.duration }
        loadArtwork(spotifyURL: snapshot.artworkURL)
    }

    private func loadArtwork(spotifyURL: URL?) {
        guard let track = nowPlaying, artworkKey != track.trackKey else { return }
        artworkKey = track.trackKey
        artworkTask = Task { [weak self] in
            let image = await ArtworkLoader.load(for: track, spotifyURL: spotifyURL)
            guard !Task.isCancelled, let self, self.nowPlaying?.trackKey == track.trackKey else { return }
            self.artwork = image?.cover
            self.glow = image?.glow
            self.tint = image?.tint
            self.artworkBrightness = image?.brightness ?? 0.5
        }
    }

    private func clearArtwork() {
        artworkTask?.cancel()
        artworkKey = nil
        artwork = nil
        glow = nil
        tint = nil
    }

    // MARK: Controls

    func send(_ command: Command) {
        control(command.rawValue)
    }

    func seek(to position: TimeInterval) {
        guard let track = nowPlaying else { return }
        clock = PlaybackClock(position: position, measuredAt: Date(), isRunning: track.isPlaying)
        control("set player position to \(Int(position))")
    }

    /// The first use makes macOS ask for permission to control the player.
    private func control(_ command: String) {
        guard let player = nowPlaying?.player, isRunning(player) else { return }
        Task { [weak self] in
            let output = await AppleScriptRunner.run("tell application id \"\(player.bundleID)\" to \(command)")
            self?.controlFailed = output == nil
        }
    }

    func openPlayer() {
        guard let player = nowPlaying?.player,
              let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: player.bundleID)
        else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    func icon(for player: MusicPlayer) -> NSImage? {
        if let icon = icons[player] { return icon }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: player.bundleID) else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icons[player] = icon
        return icon
    }

    private func isRunning(_ player: MusicPlayer) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: player.bundleID).isEmpty
    }
}
