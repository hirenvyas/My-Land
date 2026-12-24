import AppKit
import CoreImage

/// A cover, prepared once so that showing it is cheap.
struct PreparedArtwork: @unchecked Sendable {
    /// Just large enough for the open island on a Retina display.
    let cover: NSImage
    /// Small and already blurred; it is stretched to fill the island.
    let glow: NSImage
    let tint: NSColor
    let brightness: Double
}

/// Finds the cover of a song.
enum ArtworkLoader {
    static func load(for track: NowPlaying, spotifyURL: URL?) async -> PreparedArtwork? {
        await original(for: track, spotifyURL: spotifyURL).flatMap(prepare)
    }

    private static func original(for track: NowPlaying, spotifyURL: URL?) async -> NSImage? {
        switch track.player {
        case .spotify:
            guard let spotifyURL else { return nil }
            return await download(spotifyURL)
        case .appleMusic:
            if let image = await askMusicApp() { return image }
            return await searchAppleCatalog(for: track)
        }
    }

    /// Works for songs in the library. Often fails for streamed songs.
    private static func askMusicApp() async -> NSImage? {
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("MyLand-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: file) }
        let script = """
        on run argv
        tell application id "com.apple.Music" to set cover to raw data of artwork 1 of current track
        set f to open for access (POSIX file (item 1 of argv)) with write permission
        write cover to f
        close access f
        end run
        """
        guard await AppleScriptRunner.run(script, arguments: [file.path]) != nil,
              let data = try? Data(contentsOf: file) else { return nil }
        return NSImage(data: data)
    }

    /// Sends the song title and artist to Apple's public iTunes search.
    private static func searchAppleCatalog(for track: NowPlaying) async -> NSImage? {
        struct Response: Decodable {
            struct Song: Decodable { let artworkUrl100: String? }
            let results: [Song]
        }
        var components = URLComponents(string: "https://itunes.apple.com/search")
        components?.queryItems = [URLQueryItem(name: "term", value: "\(track.artist) \(track.title)"),
                                  URLQueryItem(name: "entity", value: "song"),
                                  URLQueryItem(name: "limit", value: "1")]
        guard let url = components?.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let small = try? JSONDecoder().decode(Response.self, from: data).results.first?.artworkUrl100,
              let large = URL(string: small.replacingOccurrences(of: "100x100", with: "300x300"))
        else { return nil }
        return await download(large)
    }

    private static func download(_ url: URL) async -> NSImage? {
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        return NSImage(data: data)
    }

    private static func prepare(_ image: NSImage) -> PreparedArtwork? {
        guard let source = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let cover = resize(source, to: 184),
              let small = resize(source, to: 64),
              let glow = blur(small),
              let average = averageColor(of: small) else { return nil }
        let tint = NSColor(deviceHue: average.hueComponent,
                           saturation: min(average.saturationComponent * 1.5, 0.75),
                           brightness: max(average.brightnessComponent, 0.85),
                           alpha: 1)
        return PreparedArtwork(cover: NSImage(cgImage: cover, size: CGSize(width: 92, height: 92)),
                               glow: NSImage(cgImage: glow, size: CGSize(width: 64, height: 64)),
                               tint: tint,
                               brightness: Double(average.brightnessComponent))
    }

    private static func resize(_ image: CGImage, to side: Int) -> CGImage? {
        guard let context = CGContext(data: nil,
                                      width: side,
                                      height: side,
                                      bitsPerComponent: 8,
                                      bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .high
        // Fill the square; a cover that isn't square loses its edges.
        let scale = CGFloat(side) / CGFloat(min(image.width, image.height))
        let size = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
        context.draw(image, in: CGRect(x: (CGFloat(side) - size.width) / 2,
                                       y: (CGFloat(side) - size.height) / 2,
                                       width: size.width,
                                       height: size.height))
        return context.makeImage()
    }

    private static func blur(_ image: CGImage) -> CGImage? {
        let input = CIImage(cgImage: image)
        let output = input
            .clampedToExtent()
            .applyingGaussianBlur(sigma: 6)
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1.5])
            .cropped(to: input.extent)
        return CIContext(options: [.cacheIntermediates: false]).createCGImage(output, from: input.extent)
    }

    private static func averageColor(of image: CGImage) -> NSColor? {
        var pixel = [UInt8](repeating: 0, count: 4)
        let drawn = pixel.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress,
                                          width: 1,
                                          height: 1,
                                          bitsPerComponent: 8,
                                          bytesPerRow: 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            return true
        }
        guard drawn else { return nil }
        return NSColor(deviceRed: CGFloat(pixel[0]) / 255,
                       green: CGFloat(pixel[1]) / 255,
                       blue: CGFloat(pixel[2]) / 255,
                       alpha: 1)
    }
}
