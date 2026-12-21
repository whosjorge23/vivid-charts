import Foundation

enum DistributionData {
    static func fractions(_ values: [Double]) -> [Double] {
        let valid = values.map { $0.isFinite && $0 > 0 ? $0 : 0 }
        guard let peak = valid.max(), peak > 0 else { return valid }
        // Scale first so the sum stays finite even for very large weights.
        let scaled = valid.map { $0 / peak }
        let sum = scaled.reduce(0, +)
        return scaled.map { $0 / sum }
    }

    static func levels(_ values: [Double], count: Int) -> [Int] {
        let peak = values.filter { $0.isFinite && $0 > 0 }.max() ?? 1
        return values.map {
            guard count > 1, $0.isFinite, $0 > 0 else { return 0 }
            return max(1, Int(ceil($0 / peak * Double(count - 1))))
        }
    }
}

#if os(iOS) && canImport(SwiftUI)
import SwiftUI

public struct VividDonutSegment {
    public let label: String
    public let value: Double
    public let color: Color

    public init(_ label: String, value: Double, color: Color) {
        self.label = label
        self.value = value
        self.color = color
    }
}

/// A proportional ring with an optional center caption and a percentage legend.
public struct VividDonutChart: View {
    @Environment(\.vividChartLabels) private var copy
    private let segments: [VividDonutSegment]
    private let centerText: String
    private let unit: String

    public init(segments: [VividDonutSegment], centerText: String = "", unit: String = "") {
        self.segments = segments
        self.centerText = centerText
        self.unit = unit
    }

    public var body: some View {
        let shares = DistributionData.fractions(segments.map(\.value))
        let ends = shares.reduce(into: [0.0]) { $0.append($0.last! + $1) }
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) {
                ring(ends).frame(minWidth: 130)
                legend(shares).fixedSize(horizontal: true, vertical: false)
            }
            VStack(spacing: 16) {
                ring(ends)
                legend(shares)
            }
        }
    }

    private func ring(_ ends: [Double]) -> some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            let width = size * 0.13
            ZStack {
                Circle().stroke(.secondary.opacity(0.16), lineWidth: width)
                ForEach(segments.indices, id: \.self) { i in
                    let share = ends[i + 1] - ends[i]
                    if share > 0 {
                        // Reserve room for both round caps and a small gap between neighbors.
                        let inset = 0.027
                        if share <= 2 * inset {
                            let angle = (ends[i] + share / 2) * 2 * Double.pi
                            let radius = (size - width) / 2
                            let diameter = width * (share / (2 * inset))
                            Circle()
                                .fill(segments[i].color)
                                .frame(width: diameter, height: diameter)
                                .offset(x: radius * sin(angle), y: -radius * cos(angle))
                        } else {
                            let gap = share >= 1 ? 0 : inset
                            Circle()
                                .trim(from: ends[i] + gap, to: ends[i + 1] - gap)
                                .stroke(segments[i].color, style: StrokeStyle(lineWidth: width, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                    }
                }
                VStack(spacing: 2) {
                    Text(ends.last == 0 ? copy.noData : centerText)
                        .font(.system(size: size * 0.19, weight: .bold))
                    if ends.last != 0 && !unit.isEmpty {
                        Text(unit).font(.system(size: size * 0.11)).foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.45).frame(width: size * 0.64)
            }
            .padding(width / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 220)
        .accessibilityElement(children: .combine)
    }

    private func legend(_ shares: [Double]) -> some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 16) {
            ForEach(segments.indices, id: \.self) { i in
                GridRow {
                    Circle().fill(segments[i].color).frame(width: 12, height: 12)
                    Text(segments[i].label).gridColumnAlignment(.leading)
                    Text(shares[i], format: .percent.precision(.fractionLength(0)))
                        .fontWeight(.semibold).gridColumnAlignment(.trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// A column-major activity grid. Supply one value per cell, oldest first.
public struct VividHeatmapChart: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.locale) private var locale
    private let values: [Double]
    private let rows: Int
    @Environment(\.colorScheme) private var scheme
    private let palette: [Color]
    private var colors: [Color] {
        if palette.count >= 2 { return palette }
        if scheme == .light {
            return [.secondary.opacity(0.14), Color(red: 0.64, green: 0.89, blue: 0.78),
                    Color(red: 0.19, green: 0.70, blue: 0.50), Color(red: 0, green: 0.43, blue: 0.30)]
        }
        return [
            .secondary.opacity(0.16), Color(red: 0.11, green: 0.32, blue: 0.25),
            Color(red: 0.15, green: 0.52, blue: 0.37),
            Color(red: 0.31, green: 0.87, blue: 0.65)
        ]
    }
    private let labels: [String]

    public init(values: [Double], rows: Int = 5, colors: [Color] = [], labels: [String] = []) {
        self.values = values
        self.rows = min(max(1, rows), max(1, values.count))
        self.palette = colors
        self.labels = labels
    }

    public var body: some View {
        let levels = DistributionData.levels(values, count: colors.count)
        let columns = max(1, (values.count + rows - 1) / rows)
        VStack(alignment: .trailing, spacing: 16) {
            if values.isEmpty {
                Text(copy.noData).frame(maxWidth: .infinity)
            } else {
                GeometryReader { proxy in
                    let step = proxy.size.width / (CGFloat(columns) - 0.22)
                    let side = step * 0.78
                    ForEach(values.indices, id: \.self) { i in
                        RoundedRectangle(cornerRadius: side * 0.22)
                            .fill(colors[levels[i]])
                            .frame(width: side, height: side)
                            .position(x: CGFloat(i / rows) * step + side / 2,
                                      y: CGFloat(i % rows) * step + side / 2)
                            .accessibilityLabel(labels.indices.contains(i) ? labels[i] : copy.day(i + 1))
                            .accessibilityValue(levels[i] == 0 ? copy.noActivity : values[i].formatted(.number.locale(locale)))
                    }
                }
                .aspectRatio((CGFloat(columns) - 0.22) / (CGFloat(rows) - 0.22), contentMode: .fit)
                HStack(spacing: 5) {
                    Text(copy.less)
                    ForEach(colors.indices, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 2).fill(colors[i]).frame(width: 12, height: 12)
                    }
                    Text(copy.more)
                }
                .font(.footnote).foregroundStyle(.secondary)
                .accessibilityHidden(true)
            }
        }
    }
}
#endif
