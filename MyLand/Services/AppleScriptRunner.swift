import Foundation

/// Runs AppleScript inside this process, because the App Sandbox gives the
/// permission to control Music to this app only. It runs away from the main
/// thread, so that the permission question macOS asks the first time can't
/// freeze the island.
enum AppleScriptRunner {
    struct Output: Sendable {
        let text: String
        let data: Data
    }

    /// One script at a time.
    private static let queue = DispatchQueue(label: "AppleScriptRunner", qos: .userInitiated)

    /// Returns what the script returned, or nil if it failed or was refused.
    static func run(_ source: String) async -> Output? {
        await withCheckedContinuation { continuation in
            queue.async {
                let output: Output? = autoreleasepool {
                    // A player that hangs must not block later scripts for long.
                    let script = NSAppleScript(source: "with timeout of 30 seconds\n\(source)\nend timeout")
                    var error: NSDictionary?
                    guard let result = script?.executeAndReturnError(&error), error == nil else { return nil }
                    return Output(text: result.stringValue ?? "", data: result.data)
                }
                continuation.resume(returning: output)
            }
        }
    }
}
