import SwiftUI

/// Quick actions, the last row of Home.
struct ActionsRow: View {
    let model: IslandModel

    var body: some View {
        let actions = model.actions
        HStack(spacing: 8) {
            ActionButton(title: actions.isAwake ? "Awake" : "Keep awake",
                         symbol: "cup.and.saucer.fill",
                         color: .yellow,
                         isOn: actions.isAwake) { actions.toggleAwake() }
            ActionButton(title: microphoneTitle,
                         symbol: actions.isMicrophoneMuted == true ? "mic.slash.fill" : "mic.fill",
                         color: .red,
                         isOn: actions.isMicrophoneMuted == true) { actions.toggleMicrophone() }
                .disabled(actions.isMicrophoneMuted == nil)
                .opacity(actions.isMicrophoneMuted == nil ? 0.4 : 1)
            ActionButton(title: actions.darkModeFailed ? "Not allowed" : "Dark mode",
                         symbol: "moon.fill",
                         color: .indigo,
                         isOn: actions.isDark) { actions.toggleDarkMode() }
                .help("If it isn't allowed, turn it on in Privacy & Security > Automation")
            ActionButton(title: "Screenshot", symbol: "camera.viewfinder", color: .white, isOn: false) {
                model.takeScreenshot()
            }
        }
    }

    private var microphoneTitle: String {
        switch model.actions.isMicrophoneMuted {
        case .some(true): return "Mic muted"
        case .some(false): return "Mute mic"
        case .none: return "No mic"
        }
    }
}

private struct ActionButton: View {
    let title: String
    let symbol: String
    let color: Color
    let isOn: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isOn ? Color.black : Color.white)
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(isOn ? Color.black : Color.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(isOn ? color : (isHovered ? Theme.cardHover : Theme.card),
                        in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(IslandButtonStyle())
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.18), value: isOn)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
