import Foundation
import Observation

/// One note, saved on every change.
@MainActor
@Observable
final class NoteService {
    private static let key = "quickNote"

    var text = UserDefaults.standard.string(forKey: NoteService.key) ?? "" {
        didSet { UserDefaults.standard.set(text, forKey: Self.key) }
    }
}
