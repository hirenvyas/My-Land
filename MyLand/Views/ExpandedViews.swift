import SwiftUI

/// The open island: tabs and battery beside the camera, one page below.
struct ExpandedContent: View {
    let model: IslandModel

    var body: some View {
        VStack(spacing: IslandLayout.headerGap) {
            ExpandedHeader(model: model)
                .frame(height: model.notch.height)
            page
                .padding(.horizontal, Theme.sidePadding)
                .frame(height: IslandLayout.contentHeight(of: model.tab, home: model.home))
                .id(model.tab)
                .transition(.blurReplace)
        }
    }

    @ViewBuilder
    private var page: some View {
        switch model.tab {
        case .home: HomePage(model: model)
        case .shelf: ShelfPage(shelf: model.shelf, isDropTarget: model.isDropTarget)
        case .clipboard: ClipboardPage(clipboard: model.clipboard)
        case .note: NotePage(note: model.note)
        case .system: SystemPage(system: model.system)
        }
    }
}

private struct ExpandedHeader: View {
    let model: IslandModel
    @Namespace private var highlight

    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(IslandTab.allCases, id: \.self) { tab in
                    tabButton(tab)
                }
            }
            .padding(.leading, 14)
            // The camera sits in this gap.
            Spacer(minLength: model.notch.width)
            if let battery = model.battery.status {
                HStack(spacing: 4) {
                    Text("\(battery.percent)%").monospacedDigit()
                    Image(systemName: symbol(for: battery))
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(battery.isPluggedIn ? Color.green : Theme.secondary)
                .padding(.trailing, 20)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func tabButton(_ tab: IslandTab) -> some View {
        let isSelected = model.tab == tab
        return Button { model.tab = tab } label: {
            Image(systemName: tab.symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isSelected ? Color.white : Theme.secondary)
                .frame(width: 25, height: 21)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Theme.cardHover)
                            .matchedGeometryEffect(id: "tab", in: highlight)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(IslandButtonStyle())
        .help(tab.title)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func symbol(for battery: BatteryStatus) -> String {
        if battery.isPluggedIn { return "bolt.fill" }
        switch battery.percent {
        case ..<13: return "battery.0percent"
        case ..<38: return "battery.25percent"
        case ..<63: return "battery.50percent"
        case ..<88: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
}
