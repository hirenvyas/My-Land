import SwiftUI

/// The blurred cover behind the open island. It fades to black at the top,
/// so the notch still disappears into it. The picture is already blurred
/// when it gets here, so showing it costs no more than any other picture.
struct CoverGlowView: View {
    let glow: NSImage
    let brightness: Double
    let notchHeight: CGFloat

    var body: some View {
        Color.clear
            .overlay {
                Image(nsImage: glow)
                    .resizable()
                    .scaledToFill()
            }
            .overlay(Color.black.opacity(CoverGlow.dimming(brightness: brightness)))
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    Color.black.frame(height: notchHeight)
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: 64)
                }
            }
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
