import Foundation
import IOKit.pwr_mgt
import Observation

@MainActor
@Observable
final class QuickActionService {
    private(set) var isAwake = false
    /// nil when the current microphone can't be muted.
    private(set) var isMicrophoneMuted: Bool?
    private(set) var isDark = false
    /// True when macOS refused to switch dark mode.
    private(set) var darkModeFailed = false
    @ObservationIgnored var onScreenshot: ((URL) -> Void)?
    @ObservationIgnored private var assertion: IOPMAssertionID = 0

    /// Other apps can change these too, so read them each time the island opens.
    func refresh() {
        isMicrophoneMuted = Microphone.isMuted
        isDark = UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
    }

    /// Keeps the display on. macOS ends this by itself when the app quits.
    func toggleAwake() {
        if isAwake {
            IOPMAssertionRelease(assertion)
            isAwake = false
        } else {
            let result = IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                                                     IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                                     "Keep awake is on in My Land" as CFString,
                                                     &assertion)
            isAwake = result == kIOReturnSuccess
        }
    }

    func toggleMicrophone() {
        guard let muted = isMicrophoneMuted else { return }
        Microphone.setMuted(!muted)
        isMicrophoneMuted = Microphone.isMuted
    }

    /// The first use makes macOS ask for permission to control System Events.
    func toggleDarkMode() {
        let target = !isDark
        Task { [weak self] in
            let output = await AppleScriptRunner.run("""
                tell application id "com.apple.systemevents" to tell appearance preferences to set dark mode to \(target)
                """)
            self?.darkModeFailed = output == nil
            if output != nil { self?.isDark = target }
        }
    }

    /// Lets the user select an area with Apple's own screenshot tool.
    func takeScreenshot() {
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Pictures/My Land Screenshots", isDirectory: true)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let file = folder.appendingPathComponent("Screenshot \(formatter.string(from: Date())).png")
        Task { [weak self] in
            // Time for the island to close, so it isn't in the picture.
            try? await Task.sleep(for: .milliseconds(500))
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            process.arguments = ["-i", file.path]
            process.terminationHandler = { [weak self] _ in
                Task { @MainActor [weak self] in
                    // Pressing Esc leaves no file.
                    if FileManager.default.fileExists(atPath: file.path) { self?.onScreenshot?(file) }
                }
            }
            try? process.run()
        }
    }
}
