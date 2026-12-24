import SwiftUI

/// The island itself, pinned to the top centre of the transparent window.
struct IslandView: View {
    let model: IslandModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let layout = model.layout
        let presentation = model.presentation
        let shape = IslandShape(flare: layout.flare,
                                cornerRadius: layout.cornerRadius,
                                hasNotch: model.notch.hasNotch)

        ZStack(alignment: .top) {
            shape
                .fill(Color.black)
                .shadow(color: .black.opacity(presentation == .expanded ? 0.45 : 0), radius: presentation == .expanded ? 14 : 0, y: 5)
            if presentation == .expanded, let glow = model.music.glow {
                CoverGlowView(glow: glow,
                              brightness: model.music.artworkBrightness,
                              notchHeight: model.notch.height)
                    .clipShape(shape)
                    .transition(.opacity)
            }
            content(for: presentation, wing: layout.wing)
                .frame(width: layout.width, height: layout.height, alignment: .top)
                .clipShape(shape)
        }
        .frame(width: layout.width + layout.flare * 2, height: layout.height)
        .contentShape(Rectangle())
        .dropDestination(for: URL.self) { urls, _ in
            model.shelf.add(urls)
        } isTargeted: { isTarget in
            model.isDropTarget = isTarget
        }
        .overlay(alignment: .topTrailing) {
            if layout.bubble > 0 {
                TimerBubble(timer: model.timer, size: layout.bubble)
                    .offset(x: IslandLayout.bubbleGap + layout.bubble)
                    // Grows out of the island's edge.
                    .transition(.scale(scale: 0.2, anchor: .leading).combined(with: .opacity))
            }
        }
        .opacity(model.isVisible ? 1 : 0)
        .scaleEffect(model.isVisible ? 1 : 0.6, anchor: .top)
        .padding(.top, model.notch.topOffset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .ignoresSafeArea()
        .animation(motion(for: presentation), value: presentation)
        .animation(motion(for: presentation), value: layout)
    }

    @ViewBuilder
    private func content(for presentation: IslandPresentation, wing: CGFloat) -> some View {
        switch presentation {
        case .idle:
            Color.clear
        case .compactTimer:
            CompactTimer(timer: model.timer, notch: model.notch, wing: wing)
                .transition(.blurReplace)
        case .compactMusic, .compactBoth:
            CompactMusic(music: model.music, notch: model.notch, wing: wing)
                .transition(.blurReplace)
        case .alert(let alert):
            AlertContent(alert: alert, notch: model.notch, wing: wing)
                .transition(.blurReplace)
        case .expanded:
            ExpandedContent(model: model)
                .transition(.blurReplace)
        }
    }

    /// Opens with a little bounce and closes without one, like the iPhone.
    private func motion(for presentation: IslandPresentation) -> Animation {
        if reduceMotion { return .easeInOut(duration: 0.2) }
        return presentation == .expanded
            ? .spring(response: 0.42, dampingFraction: 0.74)
            : .spring(response: 0.38, dampingFraction: 0.9)
    }
}
