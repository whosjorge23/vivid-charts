#if os(iOS) && canImport(SwiftUI)
import SwiftUI
import UIKit

struct PlotLayout {
    let width: CGFloat
    let height: CGFloat
    let axisWidth: CGFloat
    let count: Int
    let axis: VividChartAxis
    var plotWidth: CGFloat { max(1, width - axisWidth - 5) }
    var top: CGFloat { 30 }
    var bottom: CGFloat { max(top + 1, height - 27) }
    var plotHeight: CGFloat { bottom - top }
    var slot: CGFloat { plotWidth / CGFloat(max(1, count)) }
    func x(_ index: Int) -> CGFloat { (CGFloat(index) + 0.5) * slot }
    func y(_ value: Double) -> CGFloat { bottom - CGFloat(axis.fraction(for: value)) * plotHeight }
    func index(at x: CGFloat) -> Int { min(max(0, count - 1), max(0, Int(x / slot))) }
}

struct VividChartFormat {
    let locale: Locale
    let copy: VividChartLabels
    func number(_ value: Double?, decimals: Int = 0) -> String {
        guard let value, value.isFinite else { return copy.missing }
        return value.formatted(.number.locale(locale).precision(.fractionLength(decimals)))
    }
    func date(_ date: Date, template: String, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }
    func dateRange(_ point: VividChartPoint, calendar: Calendar) -> String {
        let start = date(point.date, template: "MMMd", calendar: calendar)
        guard point.endDate != point.date else { return start }
        return start + " – " + date(point.endDate, template: "MMMd", calendar: calendar)
    }
    func signed(_ value: Double?, decimals: Int = 1) -> String {
        guard let value, value.isFinite else { return copy.missing }
        return (value > 0 ? "+" : "") + number(value, decimals: decimals)
    }
    func axisLabel(_ value: Double, step: Double, calories: Bool) -> String {
        if calories && value >= 1000 {
            return (value / 1000).formatted(.number.locale(locale).precision(.fractionLength(0...2))) + copy.thousands
        }
        let decimals = abs(step - step.rounded()) < 0.000001 ? 0 : abs(step * 10 - (step * 10).rounded()) < 0.000001 ? 1 : 2
        return number(value, decimals: calories ? 0 : decimals)
    }
}

struct ChartAxes: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.locale) private var locale
    private var format: VividChartFormat { .init(locale: locale, copy: copy) }
    let layout: PlotLayout
    let points: [VividChartPoint]
    let theme: VividChartTheme
    let style: VividChartStyle
    let calories: Bool
    let calendar: Calendar

    private var labelIndices: [Int] {
        guard !points.isEmpty else { return [] }
        let weekly = points.count <= 7 && points.allSatisfy { $0.date == $0.endDate }
        let maxLabels = max(2, Int(layout.plotWidth / (weekly ? 35 : 61)))
        let n = min(points.count, weekly ? min(7, maxLabels) : min(5, maxLabels))
        guard n > 1 else { return [0] }
        return (0..<n).map { Int((Double($0) * Double(points.count - 1) / Double(n - 1)).rounded()) }
    }
    var body: some View {
        ZStack(alignment: .topLeading) {
            if style.showGrid {
                Path { p in
                    for tick in layout.axis.ticks {
                        let y = layout.y(tick)
                        p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: layout.plotWidth, y: y))
                    }
                }.stroke(theme.grid, style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
            }
            ForEach(Array(layout.axis.ticks.enumerated()), id: \.offset) { _, tick in
                Text(format.axisLabel(tick, step: layout.axis.step, calories: calories))
                    .font(.caption2.monospacedDigit()).foregroundStyle(theme.secondaryText)
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(width: layout.axisWidth, alignment: .trailing)
                    .position(x: layout.plotWidth + 5 + layout.axisWidth / 2, y: layout.y(tick))
            }
            ForEach(labelIndices, id: \.self) { index in
                let weekly = points.count <= 7 && points.allSatisfy { $0.date == $0.endDate }
                let w = min(layout.plotWidth, weekly ? 35.0 : 60.0)
                Text(format.date(points[index].date, template: weekly ? "EEE" : "MMMd", calendar: calendar))
                    .font(.caption2).foregroundStyle(theme.secondaryText)
                    .lineLimit(1).minimumScaleFactor(0.65).frame(width: w)
                    .position(x: min(layout.plotWidth - w / 2, max(w / 2, layout.x(index))), y: layout.bottom + 15)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ChartTooltip: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.locale) private var locale
    private var format: VividChartFormat { .init(locale: locale, copy: copy) }
    let point: VividChartPoint
    let value: String
    let theme: VividChartTheme
    let calendar: Calendar
    var body: some View {
        HStack(spacing: 5) {
            Text(format.dateRange(point, calendar: calendar)).foregroundStyle(theme.secondaryText)
            Text(value).fontWeight(.semibold).foregroundStyle(theme.highlight)
        }
        .font(.caption2.monospacedDigit()).lineLimit(1).minimumScaleFactor(0.65)
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(theme.tooltipBackground, in: Capsule())
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ChartInteraction: View {
    let layout: PlotLayout
    let select: @MainActor (Int) -> Void
    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .frame(width: layout.plotWidth, height: layout.plotHeight)
            .simultaneousGesture(SpatialTapGesture().onEnded { value in
                select(layout.index(at: value.location.x))
            })
            .simultaneousGesture(DragGesture(minimumDistance: 6).onChanged { value in
                guard abs(value.translation.width) >= abs(value.translation.height) else { return }
                select(layout.index(at: value.location.x))
            })
            .position(x: layout.plotWidth / 2, y: layout.top + layout.plotHeight / 2)
            .accessibilityHidden(true)
    }
}

@MainActor
func chartSelect(_ index: Int, points: [VividChartPoint], selection: Binding<Date?>,
                 style: VividChartStyle, reduceMotion: Bool) {
    guard points.indices.contains(index), selection.wrappedValue != points[index].id else { return }
    withAnimation(style.animated && !reduceMotion ? .easeInOut(duration: 0.18) : nil) {
        selection.wrappedValue = points[index].id
    }
    if style.haptics { UISelectionFeedbackGenerator().selectionChanged() }
}

@MainActor
func chartAdjust(_ direction: AccessibilityAdjustmentDirection, points: [VividChartPoint],
                 selection: Binding<Date?>, style: VividChartStyle, reduceMotion: Bool) {
    guard !points.isEmpty else { return }
    let index = points.firstIndex { $0.id == selection.wrappedValue } ?? (points.count - 1)
    switch direction {
    case .increment: chartSelect(min(points.count - 1, index + 1), points: points, selection: selection, style: style, reduceMotion: reduceMotion)
    case .decrement: chartSelect(max(0, index - 1), points: points, selection: selection, style: style, reduceMotion: reduceMotion)
    @unknown default: break
    }
}

struct ChartEmptyState: View {
    @Environment(\.vividChartLabels) private var copy
    let theme: VividChartTheme
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.xyaxis.line").font(.title2)
            Text(copy.emptyPeriod).font(.footnote)
        }.foregroundStyle(theme.secondaryText).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
#endif
