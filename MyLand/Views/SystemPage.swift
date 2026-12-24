import SwiftUI

struct SystemPage: View {
    let system: SystemService

    var body: some View {
        HStack(spacing: 10) {
            UsageCard(title: "CPU", symbol: "cpu", color: Theme.cpu, history: system.cpu,
                      detail: "\(ProcessInfo.processInfo.activeProcessorCount) cores")
            UsageCard(title: "Memory", symbol: "memorychip", color: Theme.memory, history: system.memory,
                      detail: "\(gigabytes(system.memoryUsed)) of \(gigabytes(system.memoryTotal))")
        }
    }

    private func gigabytes(_ bytes: UInt64) -> String {
        Int64(clamping: bytes).formatted(.byteCount(style: .memory))
    }
}

private struct UsageCard: View {
    let title: String
    let symbol: String
    let color: Color
    let history: UsageHistory
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Image(systemName: symbol).foregroundStyle(color)
                Text(title)
                Spacer()
                Text(detail).foregroundStyle(Theme.secondary)
            }
            .font(.system(size: 11, weight: .medium))
            Text(history.latest.map { "\(Int(($0 * 100).rounded()))%" } ?? "–")
                .font(.system(size: 26, weight: .semibold, design: .rounded).monospacedDigit())
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(alignment: .bottom) {
            ZStack {
                UsageGraph(values: history.values, isFilled: true)
                    .fill(LinearGradient(colors: [color.opacity(0.4), color.opacity(0)],
                                         startPoint: .top, endPoint: .bottom))
                UsageGraph(values: history.values, isFilled: false)
                    .stroke(color, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            }
            .frame(height: 40)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// The newest value is at the right edge.
private struct UsageGraph: Shape {
    let values: [Double]
    let isFilled: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard values.count > 1 else { return path }
        let step = rect.width / CGFloat(UsageHistory.limit - 1)
        let points = values.enumerated().map { index, value in
            CGPoint(x: rect.maxX - CGFloat(values.count - 1 - index) * step,
                    y: rect.maxY - 1 - (rect.height - 2) * CGFloat(value))
        }
        path.move(to: points[0])
        for point in points.dropFirst() { path.addLine(to: point) }
        if isFilled {
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: points[0].x, y: rect.maxY))
            path.closeSubpath()
        }
        return path
    }
}
