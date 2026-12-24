import AppKit
import Observation

/// Keeps the shelf's files. The App Sandbox forgets dropped files when the
/// app quits, so each one is saved as a security-scoped bookmark: a link
/// that carries the permission to open the file.
@MainActor
@Observable
final class ShelfService {
    private static let key = "shelfBookmarks"

    private struct Link {
        var bookmark: Data
        /// Set for files from an earlier launch, whose access must be ended.
        var scoped: URL?
    }

    private(set) var list = ShelfList()
    @ObservationIgnored private var links: [URL: Link] = [:]
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func start() {
        let saved = defaults.array(forKey: Self.key) as? [Data] ?? []
        var restored = ShelfList()
        // Oldest first, because the list adds at the front.
        for bookmark in saved.reversed() {
            guard let (file, link) = Self.resolve(bookmark) else { continue }
            if restored.add([file]) {
                links[file] = link
            } else {
                link.scoped?.stopAccessingSecurityScopedResource()
            }
        }
        restored.prune(exists: Self.exists)
        list = restored
        save()
    }

    func add(_ urls: [URL]) -> Bool {
        guard list.add(urls) else { return false }
        for url in urls {
            let file = url.standardizedFileURL
            guard links[file] == nil, list.files.contains(file) else { continue }
            links[file] = Self.bookmark(for: url).map { Link(bookmark: $0) }
        }
        save()
        return true
    }

    func remove(_ file: URL) {
        list.remove(file)
        save()
    }

    func clear() {
        list.removeAll()
        save()
    }

    func prune() {
        let before = list
        list.prune(exists: Self.exists)
        if list != before { save() }
    }

    func open(_ file: URL) { NSWorkspace.shared.open(file) }

    func airDrop() {
        NSSharingService(named: .sendViaAirDrop)?.perform(withItems: list.files)
    }

    /// Saves the links and gives up access to files that left the shelf.
    private func save() {
        let files = Set(list.files)
        for (file, link) in links where !files.contains(file) {
            link.scoped?.stopAccessingSecurityScopedResource()
            links[file] = nil
        }
        defaults.set(list.files.compactMap { links[$0]?.bookmark }, forKey: Self.key)
    }

    private static func resolve(_ bookmark: Data) -> (URL, Link)? {
        var isStale = false
        guard let url = try? URL(resolvingBookmarkData: bookmark,
                                 options: [.withSecurityScope, .withoutUI, .withoutMounting],
                                 relativeTo: nil,
                                 bookmarkDataIsStale: &isStale),
              url.startAccessingSecurityScopedResource() else { return nil }
        // A stale bookmark still works now, but may not next time.
        let fresh = isStale ? self.bookmark(for: url) : nil
        return (url.standardizedFileURL, Link(bookmark: fresh ?? bookmark, scoped: url))
    }

    private static func bookmark(for url: URL) -> Data? {
        try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
    }

    private static func exists(_ file: URL) -> Bool {
        FileManager.default.fileExists(atPath: file.path)
    }
}
