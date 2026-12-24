import Foundation

/// The files on the shelf. Only their locations are kept: the originals are
/// never copied, moved or deleted.
struct ShelfList: Equatable {
    static let limit = 30
    private(set) var files: [URL] = []

    /// Adds files at the front. Ignores web links and files already there.
    /// Returns whether anything was added.
    @discardableResult
    mutating func add(_ urls: [URL]) -> Bool {
        var added = false
        for url in urls where url.isFileURL {
            let file = url.standardizedFileURL
            guard !files.contains(file) else { continue }
            files.insert(file, at: 0)
            added = true
        }
        files = Array(files.prefix(Self.limit))
        return added
    }

    mutating func remove(_ file: URL) { files.removeAll { $0 == file } }
    mutating func removeAll() { files = [] }

    /// Drops files that were deleted or moved away.
    mutating func prune(exists: (URL) -> Bool) { files = files.filter(exists) }
}
