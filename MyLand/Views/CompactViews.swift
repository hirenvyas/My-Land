import SwiftUI

/// Puts content on both sides of the notch and leaves the camera area empty.
struct WingsLayout<Leading: View, Trailing: View>: View {
    let notch: NotchMetrics
    let wing: CGFloat
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: 0) {
            leading.frame(width: wing)
            Color.clear.frame(width: notch.width)
            trailing.frame(width: wing)
        }
        .frame(height: notch.height)
        .lineLimit(1)
    }
}

struct CompactTimer: View {
    let timer: TimerService
    let notch: NotchMetrics
    let wing: CGFloat

    var body: some View {
        if let countdown = timer.countdown {
            Ticks(countdown) { now in
                WingsLayout(notch: notch, wing: wing) {
                    TimerRing(fraction: countdown.fractionLeft(at: now), color: timer.color)
                        .frame(width: 16, height: 16)
                } trailing: {
                    Text(Countdown.format(countdown.remaining(at: now)))
                        .font(.system(size: 13, weight: .semibold).monospacedDigit())
                        .foregroundStyle(countdown.isPaused ? Color.gray : timer.color)
                        .minimumScaleFactor(0.8)
                }
            }
        }
    }
}

/// The second activity, beside the island.
struct TimerBubble: View {
    let timer: TimerService
    let size: CGFloat

    var body: some View {
        if let countdown = timer.countdown {
            Ticks(countdown, every: countdown.ringInterval) { now in
                TimerRing(fraction: countdown.fractionLeft(at: now),
                          color: countdown.isPaused ? .gray : timer.color)
                    .padding(size * 0.26)
                    .frame(width: size, height: size)
                    .background(Color.black, in: Circle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Timer, \(Countdown.format(countdown.remaining(at: now))) left")
            }
        }
    }
}

struct TimerRing: View {
    let fraction: Double
    let color: Color
    var lineWidth: CGFloat = 2.5

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.3), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityHidden(true)
    }
}

struct CompactMusic: View {
    let music: MusicService
    let notch: NotchMetrics
    let wing: CGFloat

    var body: some View {
        if let track = music.nowPlaying {
            WingsLayout(notch: notch, wing: wing) {
                Artwork(music: music, player: track.player, size: 20)
            } trailing: {
                SoundBars(isPlaying: track.isPlaying, color: music.barColor)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Playing \(track.title) by \(track.artist)")
        }
    }
}

/// The cover, or the player's icon until there is one.
struct Artwork: View {
    let music: MusicService
    let player: MusicPlayer
    let size: CGFloat

    var body: some View {
        if let cover = music.artwork {
            Image(nsImage: cover)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.2, style: .continuous))
                .transition(.opacity)
        } else if let icon = music.icon(for: player) {
            Image(nsImage: icon)
                .resizable()
                .frame(width: size, height: size)
        } else {
            Image(systemName: "music.note")
                .font(.system(size: size * 0.7))
        }
    }
}

struct AlertContent: View {
    let alert: IslandAlert
    let notch: NotchMetrics
    let wing: CGFloat

    var body: some View {
        WingsLayout(notch: notch, wing: wing) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 10)
        } trailing: {
            HStack(spacing: 5) {
                if let detail { Text(detail).monospacedDigit() }
                Image(systemName: symbol)
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(tint)
        }
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        switch alert {
        case .charging: return "Plugged in"
        case .unplugged: return "On battery"
        case .lowBattery: return "Low battery"
        case .timerDone: return "Timer done"
        case .headphones(let name, _): return name
        case .focusBreak: return "Take a break"
        case .focusWork: return "Focus"
        case .focusDone: return "Focus done"
        case .screenshot: return "Screenshot"
        }
    }

    private var detail: String? {
        switch alert {
        case .charging(let percent), .unplugged(let percent), .lowBattery(let percent): return "\(percent)%"
        case .headphones(_, let isConnected): return isConnected ? "On" : "Off"
        case .focusBreak(let minutes): return "\(minutes) min"
        case .focusWork(let round): return "Round \(round)"
        case .screenshot: return "On shelf"
        case .timerDone, .focusDone: return nil
        }
    }

    private var symbol: String {
        switch alert {
        case .charging: return "bolt.fill"
        case .unplugged: return "battery.75percent"
        case .lowBattery: return "battery.25percent"
        case .timerDone: return "bell.fill"
        case .headphones(let name, _): return AudioOutput.symbol(for: name)
        case .focusBreak: return "cup.and.saucer.fill"
        case .focusWork: return "timer"
        case .focusDone: return "checkmark.circle.fill"
        case .screenshot: return "tray.full.fill"
        }
    }

    private var tint: Color {
        switch alert {
        case .charging: return .green
        case .unplugged: return .white
        case .lowBattery: return .red
        case .timerDone: return .orange
        case .headphones(_, let isConnected): return isConnected ? .white : .gray
        case .focusBreak: return Theme.rest
        case .focusWork, .focusDone: return Theme.timer
        case .screenshot: return .white
        }
    }
}
