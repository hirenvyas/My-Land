import ImageIO
import ScreenCaptureKit
import UniformTypeIdentifiers

/// Takes the picture and saves it in Pictures > My Land Screenshots.
enum ScreenshotTaker {
    /// Shows macOS's permission question if it wasn't answered before.
    static func isAllowed() -> Bool {
        CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess()
    }

    static func capture(_ selection: AreaSelector.Selection) async throws -> URL {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let display = content.displays.first(where: { $0.displayID == selection.displayID }) else {
            throw CocoaError(.fileNoSuchFile)
        }
        // Leaves the island out of the picture.
        let ownApp = content.applications.filter { $0.processID == getpid() }
        let filter = SCContentFilter(display: display, excludingApplications: ownApp, exceptingWindows: [])
        let settings = SCStreamConfiguration()
        let scale = CGFloat(filter.pointPixelScale)
        settings.sourceRect = selection.rect
        settings.width = Int(selection.rect.width * scale)
        settings.height = Int(selection.rect.height * scale)
        settings.captureResolution = .best
        settings.showsCursor = false
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: settings)
        return try save(image, in: folder())
    }

    /// In the App Sandbox, "Pictures" is a link to the real folder.
    static func folder() throws -> URL {
        try FileManager.default
            .url(for: .picturesDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
            .resolvingSymlinksInPath()
            .appendingPathComponent("My Land Screenshots", isDirectory: true)
    }

    static func save(_ image: CGImage, in folder: URL) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let file = folder.appendingPathComponent("Screenshot \(formatter.string(from: Date())).png")
        guard let destination = CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
        return file
    }
}
