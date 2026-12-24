import Foundation

/// The camera housing of the chosen screen, or a stand-in when there is none.
struct NotchMetrics: Equatable {
    var width: CGFloat
    var height: CGFloat
    var hasNotch: Bool

    /// Used on Macs and displays without a notch: a small floating pill.
    static let floating = NotchMetrics(width: 56, height: 28, hasNotch: false)

    /// Distance from the top of the screen to the top of the island.
    var topOffset: CGFloat { hasNotch ? 0 : 4 }

    /// Works out the notch from the values `NSScreen` reports.
    /// - Parameters:
    ///   - leftAreaMaxX: right edge of the usable area left of the notch.
    ///   - rightAreaMinX: left edge of the usable area right of the notch.
    ///   - safeAreaTop: height of the strip the notch sits in.
    static func measure(leftAreaMaxX: CGFloat?,
                        rightAreaMinX: CGFloat?,
                        safeAreaTop: CGFloat) -> NotchMetrics {
        guard let leftAreaMaxX, let rightAreaMinX,
              safeAreaTop > 0, rightAreaMinX > leftAreaMaxX else { return .floating }
        return NotchMetrics(width: rightAreaMinX - leftAreaMaxX,
                            height: safeAreaTop,
                            hasNotch: true)
    }
}

/// What the Home tab has to show.
struct HomeContent: Equatable {
    /// The part that opens below the music.
    enum Drawer { case timer, actions }

    var hasMusic = false
    var hasFocus = false
    var drawer: Drawer?

    /// Without music there is room, so everything is always open.
    var showsTimer: Bool { !hasMusic || drawer == .timer }
    var showsActions: Bool { !hasMusic || drawer == .actions }

    var height: CGFloat {
        var parts: [CGFloat] = []
        if hasMusic { parts.append(IslandLayout.musicHeight) }
        if showsTimer { parts.append(hasFocus ? IslandLayout.focusHeight : IslandLayout.timerHeight) }
        if showsActions { parts.append(IslandLayout.actionsHeight) }
        return parts.reduce(0, +) + CGFloat(parts.count - 1) * IslandLayout.homeSpacing
    }
}

/// The size and corners of the black shape for one presentation.
struct IslandLayout: Equatable {
    /// Width of the black body, without the flared top corners.
    var width: CGFloat
    var height: CGFloat
    /// Radius of the outward curve where the island meets the top of the screen.
    var flare: CGFloat
    var cornerRadius: CGFloat
    /// Space on each side of the notch for compact content.
    var wing: CGFloat
    /// Width of the second activity's bubble, or 0 without one.
    var bubble: CGFloat = 0

    static let bubbleGap: CGFloat = 6

    static let musicHeight: CGFloat = 100
    static let timerHeight: CGFloat = 40
    static let focusHeight: CGFloat = 92
    static let actionsHeight: CGFloat = 36
    static let homeSpacing: CGFloat = 8
    static let headerGap: CGFloat = 8
    static let bottomPadding: CGFloat = 16
    /// Room beside the notch for the tab buttons of the open island.
    static let headerWing: CGFloat = 164

    /// The transparent window is always this big, so only the shape animates.
    static let windowSize = CGSize(width: 680, height: 380)

    static func make(for presentation: IslandPresentation,
                     notch: NotchMetrics,
                     tab: IslandTab,
                     home: HomeContent) -> IslandLayout {
        func collapsed(wing: CGFloat, flare: CGFloat) -> IslandLayout {
            IslandLayout(width: notch.width + wing * 2,
                         height: notch.height,
                         flare: notch.hasNotch ? flare : 0,
                         cornerRadius: notch.hasNotch ? 10 : notch.height / 2,
                         wing: wing)
        }

        switch presentation {
        case .idle:
            return collapsed(wing: 0, flare: 0)
        case .compactMusic:
            return collapsed(wing: 40, flare: 6)
        case .compactBoth:
            var layout = collapsed(wing: 40, flare: 6)
            layout.bubble = notch.height
            return layout
        case .compactTimer:
            return collapsed(wing: 64, flare: 6)
        case .alert:
            return collapsed(wing: 104, flare: 6)
        case .expanded:
            return IslandLayout(width: max(notch.width + headerWing * 2, 480),
                                height: notch.height + headerGap
                                    + contentHeight(of: tab, home: home) + bottomPadding,
                                flare: notch.hasNotch ? 12 : 0,
                                cornerRadius: 28,
                                wing: 0)
        }
    }

    static func contentHeight(of tab: IslandTab, home: HomeContent) -> CGFloat {
        switch tab {
        case .home: return home.height
        case .shelf: return 112
        case .clipboard: return 168
        case .note: return 140
        case .system: return 104
        }
    }

    /// The area that reacts to the pointer, in screen coordinates
    /// (origin at the bottom left, as AppKit uses).
    func hitRect(screenFrame: CGRect, notch: NotchMetrics) -> CGRect {
        let top = screenFrame.maxY - notch.topOffset
        // Two extra points at the top, so a pointer pushed against the
        // screen edge still counts as inside.
        let bubbleSide = bubble > 0 ? flare + Self.bubbleGap + bubble : 0
        return CGRect(x: screenFrame.midX - width / 2,
                      y: top - height,
                      width: width + bubbleSide,
                      height: height + 2)
    }
}
