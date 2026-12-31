import Foundation

/// One completed set. Pass sets for a single exercise in kilograms.
public struct VividStrengthSet: Equatable, Sendable {
    public let date: Date
    public let kilograms: Double
    public let reps: Int

    public init(date: Date, kilograms: Double, reps: Int) {
        self.date = date
        self.kilograms = kilograms
        self.reps = reps
    }

    /// Epley estimate for multi-rep sets. Singles use the actual load.
    public var estimatedOneRepMax: Double? {
        guard reps > 0, kilograms.isFinite, kilograms > 0 else { return nil }
        let value = reps == 1 ? kilograms : kilograms * (1 + Double(reps) / 30)
        return value.isFinite ? value : nil
    }
}

public enum VividStrengthMetric: Sendable {
    case load, estimatedOneRepMax
}

public enum VividStrengthPeriod: Sendable {
    case week, month, sixMonths, year

    var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .sixMonths: return 180
        case .year: return 365
        }
    }
}

public extension VividChartData {
    /// One point per calendar day, with the day's highest valid value or nil.
    static func strength(_ sets: [VividStrengthSet], period: VividStrengthPeriod,
                         metric: VividStrengthMetric = .estimatedOneRepMax,
                         endingAt date: Date = .now, calendar: Calendar = .current) -> [VividChartPoint] {
        let end = calendar.startOfDay(for: date)
        let days = (1 - period.days...0).compactMap { calendar.date(byAdding: .day, value: $0, to: end) }
        guard let start = days.first else { return [] }
        var best: [Date: Double] = [:]
        for set in sets where set.date >= start && set.date <= date && set.reps > 0 {
            let value = metric == .load ? set.kilograms : set.estimatedOneRepMax
            guard let value, value.isFinite, value > 0 else { continue }
            let day = calendar.startOfDay(for: set.date)
            best[day] = max(best[day] ?? 0, value)
        }
        return days.map { VividChartPoint(date: $0, value: best[$0]) }
    }
}

#if os(iOS) && canImport(SwiftUI)
import SwiftUI

/// Interactive strength history with a record line for the displayed period.
public struct VividStrengthProgressionChart: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.locale) private var locale
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var period: VividStrengthPeriod
    @State private var metric: VividStrengthMetric
    @State private var selection: Date?
    private let sets: [VividStrengthSet]
    private let exercise: String?
    private let referenceDate: Date
    private let calendar: Calendar
    private let customTheme: VividChartTheme?
    private let style: VividChartStyle

    public init(sets: [VividStrengthSet], exercise: String? = nil,
                period: VividStrengthPeriod = .year, metric: VividStrengthMetric = .estimatedOneRepMax,
                referenceDate: Date = .now, calendar: Calendar = .current,
                theme: VividChartTheme? = nil, style: VividChartStyle = .init()) {
        self.sets = sets
        self.exercise = exercise
        self.referenceDate = referenceDate
        self.calendar = calendar
        self.customTheme = theme
        self.style = style
        _period = State(initialValue: period)
        _metric = State(initialValue: metric)
    }

    private var theme: VividChartTheme { customTheme ?? .standard(for: scheme) }
    private var format: VividChartFormat { .init(locale: locale, copy: copy) }
    private var metricName: String { metric == .load ? copy.strengthLoad : copy.estimatedMax }
    private func number(_ value: Double) -> String { format.number(value, decimals: 1) }

    public var body: some View {
        let days = VividChartData.strength(sets, period: period, metric: metric,
                                           endingAt: referenceDate, calendar: calendar)
        let values = days.compactMap(\.value)
        VStack(alignment: .leading, spacing: 12) {
            Text(exercise ?? copy.strengthProgression).font(.headline)
            Picker(copy.timeRange, selection: $period) {
                Text(copy.week).tag(VividStrengthPeriod.week)
                Text(copy.month).tag(VividStrengthPeriod.month)
                Text(copy.sixMonths).tag(VividStrengthPeriod.sixMonths)
                Text(copy.year).tag(VividStrengthPeriod.year)
            }.pickerStyle(.segmented)
            Menu {
                Picker(copy.strengthProgression, selection: $metric) {
                    Text(copy.estimatedMax).tag(VividStrengthMetric.estimatedOneRepMax)
                    Text(copy.strengthLoad).tag(VividStrengthMetric.load)
                }
            } label: {
                HStack(spacing: 6) {
                    Circle().fill(theme.accent).frame(width: 9, height: 9)
                    Text(metricName).textCase(.uppercase)
                    Image(systemName: "chevron.down")
                }.font(.caption.bold()).foregroundStyle(theme.highlight)
            }
            .tint(theme.highlight)
            if let low = values.min(), let high = values.max(), let start = days.first, let end = days.last {
                ChartHeadline(value: low == high ? number(high) : number(low) + "–" + number(high),
                              unit: copy.kg, theme: theme)
                Text(format.date(start.date, template: "yMMMd", calendar: calendar) + " – " +
                     format.date(end.date, template: "yMMMd", calendar: calendar))
                    .font(.caption).foregroundStyle(theme.secondaryText)
                plot(days, record: high).frame(height: 200)
                HStack {
                    Image(systemName: "trophy.fill").accessibilityHidden(true)
                    Text(copy.periodRecord)
                    Spacer()
                    Text(number(high) + " " + copy.kg).monospacedDigit()
                }
                .font(.subheadline.bold()).foregroundStyle(theme.highlight)
                .padding(14)
                .background(LinearGradient(colors: [theme.accent.opacity(0.18), theme.gradientEnd.opacity(0.09)],
                                           startPoint: .leading, endPoint: .trailing),
                            in: RoundedRectangle(cornerRadius: 12))
                .accessibilityElement(children: .combine)
            } else {
                ChartEmptyState(theme: theme).frame(height: 200)
            }
        }
        .padding(18).background(theme.card, in: RoundedRectangle(cornerRadius: theme.cornerRadius))
        .onChange(of: period) { _, _ in selection = nil }
        .onChange(of: metric) { _, _ in selection = nil }
    }

    private func plot(_ days: [VividChartPoint], record: Double) -> some View {
        let indices = days.indices.filter { days[$0].value != nil }
        let logged = indices.map { days[$0] }
        let current = logged.first { $0.date == selection } ?? logged.last
        let axis = VividChartAxis.weight(logged)
        return GeometryReader { proxy in
            let layout = PlotLayout(width: proxy.size.width, height: proxy.size.height,
                                    axisWidth: min(40, proxy.size.width * 0.24), count: days.count, axis: axis)
            ZStack(alignment: .topLeading) {
                ChartAxes(layout: layout, points: days, theme: theme, style: style, calendar: calendar, metric: VividMetric(metricName))
                Path { path in
                    path.move(to: CGPoint(x: 0, y: layout.y(record)))
                    path.addLine(to: CGPoint(x: layout.plotWidth, y: layout.y(record)))
                }
                .stroke(theme.goal.opacity(0.8),
                        style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                Path { path in
                    for i in indices {
                        guard let value = days[i].value else { continue }
                        let point = CGPoint(x: layout.x(i), y: layout.y(value))
                        if path.isEmpty { path.move(to: point) } else { path.addLine(to: point) }
                    }
                }.stroke(theme.accent, style: StrokeStyle(lineWidth: style.lineWidth, lineJoin: .round))
                ForEach(indices, id: \.self) { i in
                    if let value = days[i].value {
                        let active = days[i].date == selection
                        Circle().fill(value == record ? theme.highlight : theme.accent)
                            .overlay(Circle().stroke(value == record ? theme.goal : theme.card, lineWidth: 1.5))
                            .frame(width: active ? 14 : 9, height: active ? 14 : 9)
                            .position(x: layout.x(i), y: layout.y(value))
                        if active && style.showTooltip {
                            ChartTooltip(point: days[i], value: number(value) + " " + copy.kg,
                                         theme: theme, calendar: calendar)
                                .frame(width: layout.plotWidth)
                                .position(x: layout.plotWidth / 2, y: 14)
                        }
                    }
                }
                ChartInteraction(layout: layout) { index in
                    if let nearest = indices.min(by: { abs($0 - index) < abs($1 - index) }) {
                        chartSelect(nearest, points: days, selection: $selection, style: style, reduceMotion: reduceMotion)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metricName)
        .accessibilityValue(current.map { format.dateRange($0, calendar: calendar) + ", " +
            format.number($0.value, decimals: 1) + " " + copy.kilograms } ?? copy.noData)
        .accessibilityHint(copy.swipeHint)
        .accessibilityAdjustableAction { direction in
            chartAdjust(direction, points: logged, selection: $selection, style: style, reduceMotion: reduceMotion)
        }
    }
}
#endif
