import AppKit
import SwiftUI

/// Decoration only: the bars move while music plays but don't follow the sound.
///
/// This is on screen for as long as music plays, so Core Animation moves the
/// bars by itself. The app does no work for it. The bars stand still in Low
/// Power Mode and with Reduce Motion.
struct SoundBars: NSViewRepresentable {
    let isPlaying: Bool
    let color: NSColor

    func makeNSView(context: Context) -> SoundBarsView { SoundBarsView() }

    func updateNSView(_ view: SoundBarsView, context: Context) {
        view.update(isPlaying: isPlaying, color: color)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: SoundBarsView, context: Context) -> CGSize? {
        SoundBarsView.size
    }
}

final class SoundBarsView: NSView {
    static let size = CGSize(width: 16, height: 16)
    private static let barWidth: CGFloat = 2.5
    private static let gap: CGFloat = 2
    private static let restingHeights: [CGFloat] = [6, 11, 8, 13]
    private static let animationKey = "bounce"

    private let bars = SoundBarsView.restingHeights.map { height in
        let bar = CALayer()
        bar.bounds = CGRect(x: 0, y: 0, width: SoundBarsView.barWidth, height: height)
        bar.cornerRadius = SoundBarsView.barWidth / 2
        return bar
    }
    private var isPlaying = false

    init() {
        super.init(frame: CGRect(origin: .zero, size: Self.size))
        wantsLayer = true
        for (index, bar) in bars.enumerated() {
            bar.position = CGPoint(x: Self.barWidth / 2 + CGFloat(index) * (Self.barWidth + Self.gap),
                                   y: Self.size.height / 2)
            layer?.addSublayer(bar)
        }
        setAccessibilityHidden(true)
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(powerModeChanged(_:)),
                                               name: Notification.Name.NSProcessInfoPowerStateDidChange,
                                               object: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used") }

    func update(isPlaying: Bool, color: NSColor) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        bars.forEach { $0.backgroundColor = color.cgColor }
        CATransaction.commit()
        self.isPlaying = isPlaying
        updateAnimation()
    }

    /// Core Animation drops animations when a view leaves its window.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateAnimation()
    }

    /// This notification can arrive on any thread.
    @objc private nonisolated func powerModeChanged(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in self?.updateAnimation() }
    }

    private func updateAnimation() {
        let shouldMove = isPlaying && window != nil
            && !ProcessInfo.processInfo.isLowPowerModeEnabled
            && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        for (index, bar) in bars.enumerated() {
            guard shouldMove else {
                bar.removeAnimation(forKey: Self.animationKey)
                continue
            }
            guard bar.animation(forKey: Self.animationKey) == nil else { continue }
            let bounce = CAKeyframeAnimation(keyPath: "bounds.size.height")
            bounce.values = [5, 13, 7, 14, 4, 10, 5]
            bounce.duration = 1.5 + Double(index) * 0.35
            bounce.timeOffset = Double(index) * 0.4
            bounce.repeatCount = .infinity
            // A few frames are enough for this; the default is up to 120.
            bounce.preferredFrameRateRange = CAFrameRateRange(minimum: 8, maximum: 15, preferred: 12)
            bar.add(bounce, forKey: Self.animationKey)
        }
    }
}
