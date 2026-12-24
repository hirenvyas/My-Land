import SwiftUI

struct HomePage: View {
    let model: IslandModel

    var body: some View {
        let home = model.home
        VStack(spacing: IslandLayout.homeSpacing) {
            if let track = model.music.nowPlaying {
                MusicCard(model: model, track: track)
                    .frame(height: IslandLayout.musicHeight)
            }
            if home.showsTimer { timer }
            if home.showsActions {
                ActionsRow(model: model)
                    .frame(height: IslandLayout.actionsHeight)
                    .transition(.blurReplace)
            }
        }
    }

    @ViewBuilder
    private var timer: some View {
        if let focus = model.timer.focus, let countdown = model.timer.countdown {
            FocusCard(timer: model.timer, focus: focus, countdown: countdown)
                .frame(height: IslandLayout.focusHeight)
                .transition(.blurReplace)
        } else {
            TimerRow(timer: model.timer)
                .frame(height: IslandLayout.timerHeight)
                .transition(.blurReplace)
        }
    }
}

private struct MusicCard: View {
    let model: IslandModel
    let track: NowPlaying
    private var music: MusicService { model.music }

    var body: some View {
        HStack(spacing: 16) {
            Button { music.openPlayer() } label: {
                Artwork(music: music, player: track.player, size: 92)
                    // The cover's own colour glows on the black behind it.
                    .shadow(color: music.tintColor.opacity(0.45), radius: 18)
            }
            .buttonStyle(IslandButtonStyle())
            .accessibilityLabel("Open \(track.player.displayName)")

            VStack(alignment: .leading, spacing: 0) {
                details
                Spacer(minLength: 2)
                HStack(spacing: 0) {
                    DrawerButton(model: model, drawer: .timer)
                    Spacer()
                    controls
                    Spacer()
                    DrawerButton(model: model, drawer: .actions)
                }
            }
        }
    }

    /// Title and progress. Moving the pointer back here closes the drawer.
    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.system(size: 15, weight: .semibold))
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(music.controlFailed ? Color.orange : Theme.secondary)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                SoundBars(isPlaying: track.isPlaying, color: music.barColor)
            }
            Spacer(minLength: 4)
            if let clock = music.clock, let duration = track.duration {
                PlaybackBar(clock: clock, duration: duration, tint: .white) {
                    music.seek(to: $0)
                }
            }
        }
        .contentShape(Rectangle())
        .onHover { if $0 { model.homeDrawer = nil } }
    }

    private var controls: some View {
        HStack(spacing: 22) {
            control("backward.fill", 15, "Previous track", .previous)
            control(track.isPlaying ? "pause.fill" : "play.fill", 21,
                    track.isPlaying ? "Pause" : "Play", .playPause)
            control("forward.fill", 15, "Next track", .next)
        }
    }

    private var subtitle: String {
        music.controlFailed ? "Allow in Privacy & Security > Automation" : track.artist
    }

    private func control(_ symbol: String, _ size: CGFloat, _ label: String,
                         _ command: MusicService.Command) -> some View {
        Button { music.send(command) } label: {
            Image(systemName: symbol)
                .font(.system(size: size))
                .frame(width: 32, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(IslandButtonStyle())
        .accessibilityLabel(label)
    }
}

/// Elapsed time, a bar to click or drag, and time left.
private struct PlaybackBar: View {
    let clock: PlaybackClock
    let duration: TimeInterval
    let tint: Color
    let seek: (TimeInterval) -> Void
    @State private var dragged: Double?
    @State private var isHovered = false

    var body: some View {
        Ticks(isRunning: clock.isRunning, start: clock.measuredAt.addingTimeInterval(-clock.position), interval: 1) { now in
            let position = dragged.map { $0 * duration } ?? clock.position(at: now, duration: duration)
            HStack(spacing: 8) {
                time(position)
                bar(fraction: position / duration)
                time(duration - position)
            }
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }

    private func time(_ seconds: TimeInterval) -> some View {
        Text(Countdown.format((seconds + 0.05).rounded(.down)))
            .font(.system(size: 10, weight: .medium).monospacedDigit())
            .foregroundStyle(Theme.secondary)
    }

    private func bar(fraction: Double) -> some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.2))
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, space.size.width * fraction))
            }
            .frame(height: isHovered || dragged != nil ? 7 : 4)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { dragged = clamp($0.location.x / space.size.width) }
                .onEnded {
                    seek(clamp($0.location.x / space.size.width) * duration)
                    dragged = nil
                })
        }
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.15), value: isHovered)
    }

    private func clamp(_ value: Double) -> Double { min(1, max(0, value)) }
}

/// Opens its part of Home when the pointer reaches it, or on a click.
private struct DrawerButton: View {
    let model: IslandModel
    let drawer: HomeContent.Drawer

    var body: some View {
        Button { model.homeDrawer = drawer } label: {
            icon
                .frame(width: 28, height: 28)
                .background(model.homeDrawer == drawer ? Theme.cardOpen : Theme.card, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(IslandButtonStyle())
        .onHover { if $0 { model.homeDrawer = drawer } }
        .accessibilityLabel(drawer == .timer ? "Timer" : "Quick actions")
    }

    @ViewBuilder
    private var icon: some View {
        if drawer == .timer, let countdown = model.timer.countdown {
            // A running timer shows its progress instead of the icon.
            Ticks(countdown, every: countdown.ringInterval) { now in
                TimerRing(fraction: countdown.fractionLeft(at: now), color: model.timer.color)
                    .frame(width: 15, height: 15)
            }
        } else {
            Image(systemName: drawer == .timer ? "timer" : "bolt.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(drawer == .timer ? Theme.timer : Color.white)
        }
    }
}

private struct FocusCard: View {
    let timer: TimerService
    let focus: FocusSession
    let countdown: Countdown

    var body: some View {
        HStack(spacing: 18) {
            Ticks(countdown) { now in
                ZStack {
                    TimerRing(fraction: countdown.fractionLeft(at: now),
                              color: timer.color,
                              lineWidth: 7)
                        .padding(4)
                    Text(Countdown.format(countdown.remaining(at: now)))
                        .font(.system(size: 19, weight: .semibold).monospacedDigit())
                        .foregroundStyle(countdown.isPaused ? Theme.secondary : Color.white)
                }
                .frame(width: IslandLayout.focusHeight, height: IslandLayout.focusHeight)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(focus.title)
                    .font(.system(size: 15, weight: .semibold))
                Text(focus.nextStep)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
                HStack(spacing: 8) {
                    PillButton(countdown.isPaused ? "Resume" : "Pause") { timer.togglePause() }
                    PillButton("Skip") { timer.skipFocusPart() }
                    PillButton("End") { timer.cancel() }
                    Spacer()
                    rounds
                }
                .padding(.top, 8)
            }
        }
    }

    private var rounds: some View {
        HStack(spacing: 6) {
            ForEach(1...FocusSession.rounds, id: \.self) { round in
                Circle()
                    .fill(round <= focus.round ? Theme.timer : Color.white.opacity(0.25))
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityHidden(true)
    }
}

struct TimerRow: View {
    static let presets = [1, 5, 10, 25]
    let timer: TimerService

    var body: some View {
        HStack(spacing: 8) {
            if let countdown = timer.countdown {
                running(countdown)
            } else {
                Image(systemName: "timer")
                    .foregroundStyle(Theme.timer)
                    .accessibilityHidden(true)
                Text("Timer")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                ForEach(Self.presets, id: \.self) { minutes in
                    PillButton("\(minutes) min") { timer.start(minutes: minutes) }
                }
                PillButton("Focus") { timer.startFocus() }
            }
        }
    }

    @ViewBuilder
    private func running(_ countdown: Countdown) -> some View {
        Ticks(countdown) { now in
            HStack(spacing: 10) {
                TimerRing(fraction: countdown.fractionLeft(at: now), color: Theme.timer)
                    .frame(width: 22, height: 22)
                Text(Countdown.format(countdown.remaining(at: now)))
                    .font(.system(size: 24, weight: .medium).monospacedDigit())
                    .foregroundStyle(countdown.isPaused ? Color.gray : Theme.timer)
            }
        }
        Spacer()
        PillButton(countdown.isPaused ? "Resume" : "Pause") { timer.togglePause() }
        PillButton("Cancel") { timer.cancel() }
    }
}
