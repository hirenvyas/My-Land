import SwiftUI

/// The black shape. With a notch, its top corners flare outward into the
/// screen edge. Without one, it is a rounded rectangle.
struct IslandShape: Shape {
    var flare: CGFloat
    var cornerRadius: CGFloat
    var hasNotch: Bool

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(flare, cornerRadius) }
        set {
            flare = newValue.first
            cornerRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        // A spring can overshoot below zero, so clamp both values.
        let radius = max(0, min(cornerRadius, rect.height / 2, rect.width / 2))
        guard hasNotch else {
            return Path(roundedRect: rect, cornerRadius: radius, style: .continuous)
        }
        let flare = max(0, min(flare, rect.height - radius))
        let left = rect.minX + flare
        let right = rect.maxX - flare

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: left, y: rect.minY + flare),
                          control: CGPoint(x: left, y: rect.minY))
        path.addLine(to: CGPoint(x: left, y: rect.maxY - radius))
        path.addQuadCurve(to: CGPoint(x: left + radius, y: rect.maxY),
                          control: CGPoint(x: left, y: rect.maxY))
        path.addLine(to: CGPoint(x: right - radius, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: right, y: rect.maxY - radius),
                          control: CGPoint(x: right, y: rect.maxY))
        path.addLine(to: CGPoint(x: right, y: rect.minY + flare))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY),
                          control: CGPoint(x: right, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
