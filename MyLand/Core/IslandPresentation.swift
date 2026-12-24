import Foundation

/// A short message that takes over the island for a few seconds.
enum IslandAlert: Equatable {
    case charging(percent: Int)
    case unplugged(percent: Int)
    case lowBattery(percent: Int)
    case timerDone
    case headphones(name: String, isConnected: Bool)
    case focusBreak(minutes: Int)
    case focusWork(round: Int)
    case focusDone
    case screenshot
}

/// The pages of the open island.
enum IslandTab: String, CaseIterable {
    case home, shelf, clipboard, note, system

    var title: String {
        switch self {
        case .home: return "Home"
        case .shelf: return "File shelf"
        case .clipboard: return "Clipboard history"
        case .note: return "Quick note"
        case .system: return "CPU and memory"
        }
    }

    var symbol: String {
        switch self {
        case .home: return "house.fill"
        case .shelf: return "tray.full.fill"
        case .clipboard: return "doc.on.clipboard.fill"
        case .note: return "note.text"
        case .system: return "cpu.fill"
        }
    }
}

/// What the island is showing right now.
enum IslandPresentation: Equatable {
    case idle
    case compactTimer
    case compactMusic
    /// Music in the notch, the timer in a small bubble beside it.
    case compactBoth
    case alert(IslandAlert)
    case expanded

    /// Highest priority first: pointer on the island, alert, then timer and music.
    static func resolve(isExpanded: Bool,
                        alert: IslandAlert?,
                        hasTimer: Bool,
                        isMusicPlaying: Bool) -> IslandPresentation {
        if isExpanded { return .expanded }
        if let alert { return .alert(alert) }
        if hasTimer { return isMusicPlaying ? .compactBoth : .compactTimer }
        if isMusicPlaying { return .compactMusic }
        return .idle
    }
}
