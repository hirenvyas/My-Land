import AppKit
import Observation

@MainActor
@Observable
final class ShelfService {
    private static let key = "shelfFiles"

    private(set) var list = ShelfList() {
        didSet { UserDefaults.standard.set(list.files.map(\.path), forKey: Self.key) }
    }

    func start() {
        let paths = UserDefaults.standard.stringArray(forKey: Self.key) ?? []
        var saved = ShelfList()
        saved.add(paths.reversed().map { URL(fileURLWithPath: $0) })
        saved.prune(exists: Self.exists)
        list = saved
    }

    func add(_ urls: [URL]) -> Bool { list.add(urls) }
    func remove(_ file: URL) { list.remove(file) }
    func clear() { list.removeAll() }
    func prune() { list.prune(exists: Self.exists) }
    func open(_ file: URL) { NSWorkspace.shared.open(file) }

    func airDrop() {
        NSSharingService(named: .sendViaAirDrop)?.perform(withItems: list.files)
    }

    private static func exists(_ file: URL) -> Bool {
        FileManager.default.fileExists(atPath: file.path)
    }
}
