import QuickLookThumbnailing
import SwiftUI

struct ShelfPage: View {
    let shelf: ShelfService
    let isDropTarget: Bool

    var body: some View {
        VStack(spacing: 6) {
            if shelf.list.files.isEmpty || isDropTarget {
                dropZone
            } else {
                files
            }
        }
        .animation(.easeOut(duration: 0.18), value: isDropTarget)
        .onAppear { shelf.prune() }
    }

    private var dropZone: some View {
        EmptyHint(symbol: "tray.and.arrow.down.fill",
                  title: isDropTarget ? "Let go to add" : "Drop files here",
                  detail: "Drag them out again whenever you need them")
            .background(Color.blue.opacity(isDropTarget ? 0.22 : 0),
                        in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .strokeBorder(isDropTarget ? Color.blue : Color.white.opacity(0.22),
                                  style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
            }
    }

    @ViewBuilder
    private var files: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(shelf.list.files, id: \.self) { file in
                    ShelfItem(file: file, shelf: shelf)
                }
            }
        }
        .frame(height: 80)
        HStack(spacing: 8) {
            Text(shelf.list.files.count == 1 ? "1 file" : "\(shelf.list.files.count) files")
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondary)
            Spacer()
            PillButton("AirDrop") { shelf.airDrop() }
            PillButton("Clear") { shelf.clear() }
        }
    }
}

private struct ShelfItem: View {
    let file: URL
    let shelf: ShelfService
    @State private var preview: NSImage?
    @State private var isHovered = false

    var body: some View {
        VStack(spacing: 4) {
            Image(nsImage: preview ?? NSWorkspace.shared.icon(forFile: file.path))
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 46)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            Text(file.lastPathComponent)
                .font(.system(size: 10))
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(6)
        .frame(width: 78, height: 78)
        .background(isHovered ? Theme.cardHover : Theme.card,
                    in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if isHovered {
                Button { shelf.remove(file) } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.white)
                        .padding(3)
                }
                .buttonStyle(IslandButtonStyle())
                .accessibilityLabel("Remove from shelf")
            }
        }
        .onHover { isHovered = $0 }
        .onTapGesture(count: 2) { shelf.open(file) }
        .onDrag { NSItemProvider(object: file as NSURL) }
        .help("\(file.lastPathComponent)\nDrag it out, or double-click to open")
        .task(id: file) { await loadPreview() }
    }

    private func loadPreview() async {
        let request = QLThumbnailGenerator.Request(fileAt: file,
                                                   size: CGSize(width: 60, height: 46),
                                                   scale: 2,
                                                   representationTypes: .thumbnail)
        preview = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
    }
}
