import SwiftUI

extension Accent {
    var color: Color {
        switch self {
        case .violet: return .purple
        case .blue: return .blue
        case .mint: return .mint
        case .orange: return .orange
        case .pink: return .pink
        }
    }
}

struct TimeVisual: View {
    let progress: ProgressSnapshot
    let style: VisualStyle
    let accent: Accent
    var dotCount: Int = 48
    var compact = false

    private var color: Color { accent.color }

    var body: some View {
        Group {
            switch style {
            case .dots:
                DotField(progress: progress.displayFraction, color: color, count: dotCount, compact: compact)
            case .line:
                ProgressLine(progress: progress.displayFraction, color: color, compact: compact)
            case .dial:
                ProgressDial(progress: progress.displayFraction, color: color, compact: compact)
            case .horizon:
                Horizon(progress: progress.displayFraction, color: color)
            case .blocks:
                TimeBlocks(progress: progress.displayFraction, color: color, count: dotCount)
            }
        }
        .accessibilityLabel("\(progress.percent) percent \(progress.direction.shortTitle)")
    }
}

private struct DotField: View {
    let progress: Double
    let color: Color
    let count: Int
    let compact: Bool

    var body: some View {
        GeometryReader { proxy in
            let columns = max(4, Int(proxy.size.width / (compact ? 12 : 16)))
            let filled = Int((Double(count) * progress).rounded(.down))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: compact ? 4 : 6), spacing: compact ? 4 : 6), count: columns), spacing: compact ? 4 : 6) {
                ForEach(0..<count, id: \.self) { index in
                    Circle()
                        .fill(index < filled ? color : Color.secondary.opacity(0.16))
                        .overlay {
                            if index == filled && filled < count {
                                Circle().stroke(color.opacity(0.65), lineWidth: 1.5)
                            }
                        }
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
    }
}

private struct ProgressLine: View {
    let progress: Double
    let color: Color
    let compact: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.13))
                Capsule().fill(color.gradient)
                    .frame(width: max(compact ? 5 : 8, proxy.size.width * progress))
                Circle()
                    .fill(.background)
                    .overlay(Circle().stroke(color, lineWidth: 2))
                    .frame(width: compact ? 12 : 18, height: compact ? 12 : 18)
                    .offset(x: max(0, min(proxy.size.width - (compact ? 12 : 18), proxy.size.width * progress - (compact ? 6 : 9))))
            }
            .frame(height: compact ? 8 : 14)
            .frame(maxHeight: .infinity)
        }
    }
}

private struct ProgressDial: View {
    let progress: Double
    let color: Color
    let compact: Bool

    var body: some View {
        GeometryReader { proxy in
            let line = compact ? 7.0 : 13.0
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.14), lineWidth: line)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(color.gradient, style: StrokeStyle(lineWidth: line, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(Int((progress * 100).rounded()))%")
                        .font(compact ? .caption.bold() : .title2.bold())
                        .monospacedDigit()
                    if !compact { Text("visible").font(.caption2).foregroundStyle(.secondary) }
                }
            }
            .padding(line / 2)
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

private struct Horizon: View {
    let progress: Double
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            let x = max(10, min(proxy.size.width - 10, proxy.size.width * progress))
            ZStack(alignment: .bottomLeading) {
                Capsule().fill(Color.secondary.opacity(0.15)).frame(height: 2)
                Rectangle()
                    .fill(LinearGradient(colors: [color.opacity(0.08), color.opacity(0.7)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: x, height: 2)
                Circle()
                    .fill(color)
                    .shadow(color: color.opacity(0.55), radius: 7)
                    .frame(width: 14, height: 14)
                    .offset(x: x - 7, y: -6)
                Text("NOW")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                    .offset(x: max(0, min(proxy.size.width - 30, x - 14)), y: -26)
            }
            .frame(height: proxy.size.height)
        }
    }
}

private struct TimeBlocks: View {
    let progress: Double
    let color: Color
    let count: Int

    var body: some View {
        GeometryReader { proxy in
            let columns = max(3, Int(proxy.size.width / 30))
            let filled = Int((Double(count) * progress).rounded(.down))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: columns), spacing: 5) {
                ForEach(0..<count, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(index < filled ? color : Color.secondary.opacity(0.13))
                        .aspectRatio(1.35, contentMode: .fit)
                }
            }
        }
    }
}

struct UrgencyPill: View {
    let progress: ProgressSnapshot

    private var status: (String, Color) {
        if progress.isComplete { return ("Complete", .green) }
        switch progress.completedFraction {
        case 0..<0.5: return ("Plenty of room", .secondary)
        case 0.5..<0.8: return ("Focus window", .orange)
        default: return ("Urgent", .red)
        }
    }

    var body: some View {
        Label(status.0, systemImage: status.0 == "Urgent" ? "bolt.fill" : "circle.fill")
            .font(.caption.weight(.medium))
            .foregroundStyle(status.1)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(status.1.opacity(0.12), in: Capsule())
    }
}
