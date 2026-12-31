#if os(iOS) && canImport(SwiftUI)
import SwiftUI

/// A signed bar chart. Pass chronological points with unique dates.
/// Selection is a bucket's start date, or nil for the default highlight.
public struct VividRoundedBarChart: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.locale) private var locale
    private var format: VividChartFormat { .init(locale: locale, copy: copy) }
    private let metric: VividMetric?
    private var presentation: VividMetric { metric ?? VividMetric(copy.barChart) }
    private let points: [VividChartPoint]
    private let goal: Double?
    private let calendar: Calendar
    private let customTheme: VividChartTheme?
    private let style: VividChartStyle
    @Binding private var externalSelection: Date?
    private let hasExternalSelection: Bool
    @State private var internalSelection: Date?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .caption2) private var axisWidth: CGFloat = 42
    @State private var appeared = false

    public init(points: [VividChartPoint], goal: Double? = nil, selection: Binding<Date?>? = nil,
                calendar: Calendar = .current, theme: VividChartTheme? = nil, style: VividChartStyle = .init(),
                metric: VividMetric? = nil) {
        self.metric = metric
        self.points = points.sorted { $0.date < $1.date }
        self.goal = goal.flatMap { $0.isFinite ? $0 : nil }
        _externalSelection = selection ?? .constant(nil); hasExternalSelection = selection != nil; self.calendar = calendar; self.customTheme = theme; self.style = style
    }

    private var selectionBinding: Binding<Date?> { hasExternalSelection ? $externalSelection : $internalSelection }
    private var selection: Date? { selectionBinding.wrappedValue }
    private var theme: VividChartTheme { customTheme ?? .standard(for: colorScheme) }
    private var selectedIndex: Int? { points.firstIndex { $0.id == selection } }
    private var highlightedIndex: Int? { selectedIndex ?? points.lastIndex { $0.value != nil } }
    private var axis: VividChartAxis { presentation.axis(points, includeZero: true, goal: goal) }
    private var hasData: Bool { points.contains { $0.value != nil } }

    public var body: some View {
        GeometryReader { proxy in
            let layout = PlotLayout(width: proxy.size.width, height: proxy.size.height,
                                    axisWidth: min(axisWidth, proxy.size.width * 0.24), count: points.count, axis: axis)
            if hasData {
                ZStack(alignment: .topLeading) {
                    ChartAxes(layout: layout, points: points, theme: theme, style: style, calendar: calendar, metric: presentation)
                    bars(layout)
                        .opacity(appeared || !style.animated || reduceMotion ? 1 : 0)
                    if let goal {
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: layout.y(goal)))
                            p.addLine(to: CGPoint(x: layout.plotWidth, y: layout.y(goal)))
                        }.stroke(theme.goal.opacity(0.8), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                        if selectedIndex == nil || !style.showTooltip {
                            Text(presentation.goalLabel?(goal, locale) ?? copy.goalLine(presentation.value(goal, locale: locale)))
                                .lineLimit(1).minimumScaleFactor(0.6)
                                .font(.caption2.monospacedDigit()).foregroundStyle(theme.goal)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(theme.tooltipBackground, in: Capsule())
                                .frame(width: min(layout.plotWidth, 112), alignment: .trailing)
                                .position(x: layout.plotWidth - min(layout.plotWidth, 112) / 2, y: 14)
                        }
                    }
                    if let index = selectedIndex, style.showTooltip {
                        let point = points[index]
                        let tooltipWidth = min(layout.plotWidth, 190)
                        ChartTooltip(point: point, value: point.value.map { presentation.value($0, locale: locale) } ?? copy.noData,
                                     theme: theme, calendar: calendar, caption: presentation.xLabel?(point, locale))
                            .frame(width: tooltipWidth)
                            .position(x: min(layout.plotWidth - tooltipWidth / 2, max(tooltipWidth / 2, layout.x(index))), y: 14)
                    }
                    ChartInteraction(layout: layout) { index in
                        chartSelect(index, points: points, selection: selectionBinding, style: style, reduceMotion: reduceMotion)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            } else {
                ChartEmptyState(theme: theme)
            }
        }
        .frame(minHeight: 140)
        .onAppear {
            withAnimation(style.animated && !reduceMotion ? .easeOut(duration: 0.35) : nil) { appeared = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.title)
        .accessibilityValue(accessibleValue)
        .accessibilityHint(copy.swipeHint)
        .accessibilityAdjustableAction { direction in
            chartAdjust(direction, points: points, selection: selectionBinding, style: style, reduceMotion: reduceMotion)
        }
    }

    private var accessibleValue: String {
        guard hasData, let index = highlightedIndex else { return copy.noData }
        let point = points[index]
        let caption = presentation.xLabel?(point, locale) ?? format.dateRange(point, calendar: calendar)
        return caption + ", " + (point.value.map { presentation.value($0, locale: locale, spoken: true) } ?? copy.noData)
    }

    private func bars(_ layout: PlotLayout) -> some View {
        let width = max(0.5, layout.slot * min(1, max(0.1, style.barWidthRatio)))
        let radius = min(max(0, style.barCornerRadius), width / 2)
        return ZStack(alignment: .topLeading) {
            ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                if style.showBarTracks {
                    RoundedRectangle(cornerRadius: radius)
                        .fill(theme.track)
                        .frame(width: width, height: layout.plotHeight)
                        .position(x: layout.x(index), y: layout.top + layout.plotHeight / 2)
                }
                if let value = point.value {
                    let baseline = layout.y(0)
                    let height = max(1, abs(baseline - layout.y(value)))
                    RoundedRectangle(cornerRadius: radius)
                        .fill(LinearGradient(colors: index == highlightedIndex ? [theme.highlight, theme.accent] : [theme.accent, theme.gradientEnd],
                                             startPoint: .top, endPoint: .bottom))
                        .opacity(index == highlightedIndex ? 1 : 0.82)
                        .frame(width: width, height: height)
                        .position(x: layout.x(index), y: baseline + (value < 0 ? height : -height) / 2)
                } else if index == selectedIndex {
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(theme.highlight.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .frame(width: width, height: layout.plotHeight)
                        .position(x: layout.x(index), y: layout.top + layout.plotHeight / 2)
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
#endif
