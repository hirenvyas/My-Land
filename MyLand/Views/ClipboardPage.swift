import SwiftUI

struct ClipboardPage: View {
    let clipboard: ClipboardService
    @State private var copied: UUID?

    var body: some View {
        if !clipboard.isEnabled {
            VStack(spacing: 10) {
                EmptyHint(symbol: "doc.on.clipboard",
                          title: "Keep the last 20 texts you copy?",
                          detail: "Only in memory, never saved. Text that password managers mark as private is skipped.")
                PillButton("Turn On") { clipboard.setEnabled(true) }
            }
        } else if clipboard.history.items.isEmpty {
            VStack(spacing: 10) {
                EmptyHint(symbol: "doc.on.clipboard", title: "Nothing copied yet",
                          detail: "Text you copy from now on appears here")
                PillButton("Turn Off") { clipboard.setEnabled(false) }
            }
        } else {
            list
        }
    }

    private var list: some View {
        VStack(spacing: 6) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    ForEach(clipboard.history.items) { item in
                        ClipboardRow(item: item, isCopied: copied == item.id) {
                            clipboard.copy(item)
                            copied = item.id
                        } remove: {
                            clipboard.remove(item)
                        }
                    }
                }
            }
            HStack(spacing: 8) {
                Text("Click to copy again")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondary)
                Spacer()
                PillButton("Turn Off") { clipboard.setEnabled(false) }
                PillButton("Clear") { clipboard.clear() }
            }
        }
    }
}

private struct ClipboardRow: View {
    let item: ClipboardHistory.Item
    let isCopied: Bool
    let copy: () -> Void
    let remove: () -> Void
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 8) {
            Button(action: copy) {
                HStack(spacing: 8) {
                    Text(preview)
                        .font(.system(size: 12))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isCopied ? Color.green : Theme.secondary)
                        .opacity(isCopied || isHovered ? 1 : 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(IslandButtonStyle())
            .accessibilityLabel("Copy \(preview)")
            if isHovered {
                Button(action: remove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.secondary)
                        .contentShape(Rectangle())
                }
                .buttonStyle(IslandButtonStyle())
                .accessibilityLabel("Remove")
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 28)
        .background(isHovered ? Theme.cardHover : Theme.card,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onHover { isHovered = $0 }
    }

    /// The first part on one line.
    private var preview: String {
        item.text.prefix(200)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}
