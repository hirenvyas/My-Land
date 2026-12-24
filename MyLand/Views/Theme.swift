import SwiftUI

/// The shared look: white on black, soft grey cards, one colour per activity.
enum Theme {
    static let card = Color.white.opacity(0.13)
    static let cardHover = Color.white.opacity(0.24)
    static let cardOpen = Color.white.opacity(0.36)
    static let secondary = Color.white.opacity(0.7)
    static let cardRadius: CGFloat = 12
    static let sidePadding: CGFloat = 22

    static let timer = Color.orange
    static let rest = Color.mint
    static let cpu = Color.cyan
    static let memory = Color.purple
}

extension TimerService {
    /// Orange for work and plain timers, mint for a break.
    var color: Color { focus?.isBreak == true ? Theme.rest : Theme.timer }
}

extension MusicService {
    /// Taken from the cover; green until there is one.
    var barColor: NSColor { tint ?? .systemGreen }
    var tintColor: Color { Color(nsColor: barColor) }
}

struct IslandButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.6 : 1)
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// A small rounded text button.
struct PillButton: View {
    let title: String
    let action: () -> Void
    @State private var isHovered = false

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(isHovered ? Theme.cardHover : Theme.card, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(IslandButtonStyle())
        .onHover { isHovered = $0 }
    }
}

/// Shown when a page has nothing in it yet.
struct EmptyHint: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Theme.secondary)
                .padding(.bottom, 2)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
