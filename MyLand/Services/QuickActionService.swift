import AppKit
import IOKit.pwr_mgt
import Observation

@MainActor
@Observable
final class QuickActionService {
    private(set) var isAwake = false
    /// nil when the current microphone can't be muted.
    private(set) var isMicrophoneMuted: Bool?
    /// True when macOS doesn't allow My Land to record the screen.
    private(set) var screenshotRefused = false
    @ObservationIgnored var onScreenshot: ((URL) -> Void)?
    @ObservationIgnored private var assertion: IOPMAssertionID = 0
    @ObservationIgnored private var areaSelector: AreaSelector?

    /// These can change outside the app, so read them each time the island opens.
    func refresh() {
        isMicrophoneMuted = Microphone.isMuted
        if screenshotRefused { screenshotRefused = !CGPreflightScreenCaptureAccess() }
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

    /// Returns false, and shows it on the button, without the permission.
    func canTakeScreenshot() -> Bool {
        screenshotRefused = !ScreenshotTaker.isAllowed()
        return !screenshotRefused
    }

    /// Lets the user select an area. Pressing Esc takes no picture.
    func takeScreenshot() {
        guard areaSelector == nil else { return }
        let selector = AreaSelector()
        areaSelector = selector
        Task { [weak self] in
            let selection = await selector.select()
            self?.areaSelector = nil
            guard let selection else { return }
            do {
                let file = try await ScreenshotTaker.capture(selection)
                self?.onScreenshot?(file)
            } catch {
                NSSound.beep()
            }
        }
    }
}
