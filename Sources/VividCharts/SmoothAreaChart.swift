#if os(iOS) && canImport(SwiftUI)
import SwiftUI

/// An area chart with a padded, non-zero Y domain when appropriate.
/// Curves connect recorded measurements without overshooting their values.
public struct VividSmoothAreaChart: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.locale) private var locale
    private var format: VividChartFormat { .init(locale: locale, copy: copy) }
    private let metric: VividMetric?
    private var presentation: VividMetric { metric ?? VividMetric(copy.areaChart) }
    private let points: [VividChartPoint]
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

    public init(points: [VividChartPoint], selection: Binding<Date?>? = nil, calendar: Calendar = .current,
                theme: VividChartTheme? = nil, style: VividChartStyle = .init(),
                metric: VividMetric? = nil) {
        self.metric = metric
        self.points = points.sorted { $0.date < $1.date }
        _externalSelection = selection ?? .constant(nil); hasExternalSelection = selection != nil; self.calendar = calendar; self.customTheme = theme; self.style = style
    }

    private var selectionBinding: Binding<Date?> { hasExternalSelection ? $externalSelection : $internalSelection }
    private var selection: Date? { selectionBinding.wrappedValue }
    private var theme: VividChartTheme { customTheme ?? .standard(for: colorScheme) }
    private var axis: VividChartAxis { presentation.axis(points) }
    private var selectedIndex: Int? { points.firstIndex { $0.id == selection } }
    private var highlightedIndex: Int? { selectedIndex ?? points.lastIndex { $0.value != nil } }
    private var hasData: Bool { points.contains { $0.value != nil } }

    public var body: some View {
        GeometryReader { proxy in
            let layout = PlotLayout(width: proxy.size.width, height: proxy.size.height,
                                    axisWidth: min(axisWidth, proxy.size.width * 0.24), count: points.count, axis: axis)
            if hasData {
                ZStack(alignment: .topLeading) {
                    ChartAxes(layout: layout, points: points, theme: theme, style: style, calendar: calendar, metric: presentation)
                    area(layout).opacity(appeared || !style.animated || reduceMotion ? 1 : 0)
                    if let index = highlightedIndex {
                        marker(index, layout: layout)
                        if style.showTooltip {
                            let point = points[index]
                            let width = min(layout.plotWidth, 154)
                            ChartTooltip(point: point, value: point.value.map { presentation.value($0, locale: locale) } ?? copy.noData,
                                     theme: theme, calendar: calendar, caption: presentation.xLabel?(point, locale))
                                .frame(width: width)
                                .position(x: min(layout.plotWidth - width / 2, max(width / 2, layout.x(index))), y: 14)
                        }
                    }
                    ChartInteraction(layout: layout) { index in
                        chartSelect(index, points: points, selection: selectionBinding, style: style, reduceMotion: reduceMotion)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            } else { ChartEmptyState(theme: theme) }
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

    private func coordinates(_ layout: PlotLayout) -> [CGPoint] {
        points.enumerated().compactMap { index, point in
            guard let value = point.value else { return nil }
            return CGPoint(x: layout.x(index), y: layout.y(value))
        }
    }

    private func curve(_ coordinates: [CGPoint]) -> Path {
        Path { path in
            guard let first = coordinates.first else { return }
            path.move(to: first)
            for (a, b) in zip(coordinates, coordinates.dropFirst()) {
                let dx = (b.x - a.x) / 3
                if !style.smoothLine { path.addLine(to: b); continue }
                path.addCurve(to: b, control1: CGPoint(x: a.x + dx, y: a.y), control2: CGPoint(x: b.x - dx, y: b.y))
            }
        }
    }

    private func area(_ layout: PlotLayout) -> some View {
        let coords = coordinates(layout)
        let line = curve(coords)
        return ZStack(alignment: .topLeading) {
            if let first = coords.first, let last = coords.last, coords.count > 1 {
                let fill = Path { path in
                    path.addPath(line)
                    path.addLine(to: CGPoint(x: last.x, y: layout.bottom))
                    path.addLine(to: CGPoint(x: first.x, y: layout.bottom))
                    path.closeSubpath()
                }
                if style.showAreaFill {
                    fill.fill(LinearGradient(colors: [theme.accent.opacity(0.34), theme.accent.opacity(0.015)], startPoint: .top, endPoint: .bottom))
                }
                line.stroke(theme.highlight, style: StrokeStyle(lineWidth: max(0.5, style.lineWidth), lineCap: .round, lineJoin: .round))
            } else if let first = coords.first {
                Circle().fill(theme.highlight).frame(width: 7, height: 7).position(first)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }

    private func marker(_ index: Int, layout: PlotLayout) -> some View {
        let x = layout.x(index)
        return ZStack(alignment: .topLeading) {
            Path { p in
                p.move(to: CGPoint(x: x, y: layout.top))
                p.addLine(to: CGPoint(x: x, y: layout.bottom))
            }.stroke(theme.highlight.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            if let value = points[index].value {
                let y = layout.y(value)
                Circle().fill(theme.highlight.opacity(0.18)).frame(width: 19, height: 19).position(x: x, y: y)
                Circle().fill(theme.highlight).overlay(Circle().strokeBorder(theme.card, lineWidth: 2))
                    .frame(width: 10, height: 10).position(x: x, y: y)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
#endif
