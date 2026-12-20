#if os(iOS) && canImport(SwiftUI)
import SwiftUI

struct ChartMetric: View {
    let label: String
    let value: String
    let theme: VividChartTheme
    var emphasized = false
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.caption).foregroundStyle(theme.secondaryText)
            Text(value).font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(emphasized ? theme.highlight : Color.primary)
                .lineLimit(1).minimumScaleFactor(0.65)
                .contentTransition(.numericText())
        }.frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
    }
}

struct ChartHeader: View {
    let title: String
    let icon: String
    let iconColor: Color
    let subtitle: String
    let theme: VividChartTheme
    var action: (() -> Void)? = nil
    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: icon).font(.title3.weight(.semibold)).foregroundStyle(iconColor).accessibilityHidden(true)
            Text(title).font(.title3.bold())
            Spacer(minLength: 4)
            Text(subtitle).font(.caption).foregroundStyle(theme.secondaryText)
            if let action {
                Button(action: action) {
                    Image(systemName: "chevron.right").font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.secondaryText).frame(minWidth: 32, minHeight: 44)
                }.buttonStyle(.plain).accessibilityLabel("Open \(title) details")
            }
        }
    }
}

struct ChartHeadline: View {
    let value: String
    let unit: String
    let theme: VividChartTheme
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(value).font(.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit())
                .contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.65)
            Text(unit).font(.subheadline).foregroundStyle(theme.secondaryText)
        }.accessibilityElement(children: .combine)
    }
}

/// Weekly calories overview; optionally expose the period picker or open a detail sheet.
public struct VividCaloriesCard: View {
    private let entries: [VividCalorieEntry]
    private let goal: Double
    private let referenceDate: Date
    private let calendar: Calendar
    private let customTheme: VividChartTheme?
    private let style: VividChartStyle
    private let showsPeriodSelector: Bool
    private let onOpenDetails: (() -> Void)?
    @State private var period: VividChartPeriod
    @State private var selectedDate: Date?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 185

    public init(entries: [VividCalorieEntry], goal: Double, period: VividChartPeriod = .week,
                referenceDate: Date = .now, calendar: Calendar = .current,
                theme: VividChartTheme? = nil, style: VividChartStyle = .init(),
                showsPeriodSelector: Bool = false, onOpenDetails: (() -> Void)? = nil) {
        self.entries = entries; self.goal = goal; self.referenceDate = referenceDate; self.calendar = calendar
        self.customTheme = theme; self.style = style; self.showsPeriodSelector = showsPeriodSelector
        self.onOpenDetails = onOpenDetails; _period = State(initialValue: period)
    }
    private var theme: VividChartTheme { customTheme ?? .standard(for: colorScheme) }
    private var validGoal: Bool { goal.isFinite && goal > 0 }
    public var body: some View {
        let series = VividChartData.calories(entries, period: period, endingAt: referenceDate, goal: goal, calendar: calendar)
        let today = series.daily.last?.value
        VStack(alignment: .leading, spacing: 12) {
            ChartHeader(title: "Calories", icon: "flame.fill", iconColor: .orange,
                        subtitle: "Last \(period.dayCount) days", theme: theme, action: onOpenDetails)
            if showsPeriodSelector { VividChartPeriodSelector(selection: $period) }
            ChartHeadline(value: VividChartFormat.number(series.stats.average), unit: "kcal / day", theme: theme)
            if validGoal, let average = series.stats.average {
                Text("\(VividChartFormat.number(average / goal * 100))% of daily calorie goal")
                    .font(.caption).foregroundStyle(theme.secondaryText)
            } else { Text("Daily average · logged days").font(.caption).foregroundStyle(theme.secondaryText) }
            if series.isAggregated { Text("7-day buckets · daily average").font(.caption2).foregroundStyle(theme.secondaryText) }
            VividRoundedBarChart(points: series.points, goal: goal, selection: $selectedDate, calendar: calendar, theme: theme, style: style)
                .frame(height: min(chartHeight, 300))
            Divider().overlay(theme.grid)
            HStack(alignment: .top, spacing: 8) {
                ChartMetric(label: "Daily goal", value: validGoal ? "\(VividChartFormat.number(goal)) kcal" : "—", theme: theme)
                ChartMetric(label: "Today", value: today.map { "\(VividChartFormat.number($0)) kcal" } ?? "—", theme: theme)
                ChartMetric(label: "Remaining", value: validGoal ? today.map { "\(VividChartFormat.number(max(0, goal - $0))) kcal" } ?? "—" : "—", theme: theme, emphasized: true)
            }
        }
        .padding(16).background(theme.card, in: RoundedRectangle(cornerRadius: theme.cornerRadius))
        .onChange(of: period) { _, _ in selectedDate = nil }
        .animation(style.animated && !reduceMotion ? .easeInOut(duration: 0.35) : nil, value: period)
    }
}

/// Weight overview with local Y scale, latest measurement and first-to-last change.
public struct VividWeightCard: View {
    private let entries: [VividWeightEntry]
    private let referenceDate: Date
    private let calendar: Calendar
    private let customTheme: VividChartTheme?
    private let style: VividChartStyle
    private let showsPeriodSelector: Bool
    @State private var period: VividChartPeriod
    @State private var selectedDate: Date?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 185

    public init(entries: [VividWeightEntry], period: VividChartPeriod = .week, referenceDate: Date = .now,
                calendar: Calendar = .current, theme: VividChartTheme? = nil, style: VividChartStyle = .init(),
                showsPeriodSelector: Bool = false) {
        self.entries = entries; self.referenceDate = referenceDate; self.calendar = calendar
        self.customTheme = theme; self.style = style; self.showsPeriodSelector = showsPeriodSelector
        _period = State(initialValue: period)
    }
    private var theme: VividChartTheme { customTheme ?? .standard(for: colorScheme) }
    public var body: some View {
        let points = VividChartData.weight(entries, period: period, endingAt: referenceDate, calendar: calendar)
        let stats = VividChartData.weightStats(points)
        VStack(alignment: .leading, spacing: 12) {
            ChartHeader(title: "Weight", icon: "scalemass", iconColor: theme.accent, subtitle: "Last \(period.dayCount) days", theme: theme)
            if showsPeriodSelector { VividChartPeriodSelector(selection: $period) }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                ChartHeadline(value: VividChartFormat.number(stats.latest, decimals: 1), unit: "kg", theme: theme)
                if let change = stats.change {
                    Text("\(VividChartFormat.signed(change)) kg").font(.subheadline.weight(.medium).monospacedDigit())
                        .foregroundStyle(theme.highlight).contentTransition(.numericText())
                }
            }
            Text("Average \(VividChartFormat.number(stats.average, decimals: 1)) kg")
                .font(.caption).foregroundStyle(theme.secondaryText)
            VividSmoothAreaChart(points: points, selection: $selectedDate, calendar: calendar, theme: theme, style: style)
                .frame(height: min(chartHeight, 300))
            Divider().overlay(theme.grid)
            HStack(alignment: .top, spacing: 8) {
                ChartMetric(label: "Lowest", value: stats.lowest.map { "\(VividChartFormat.number($0, decimals: 1)) kg" } ?? "—", theme: theme)
                ChartMetric(label: "Highest", value: stats.highest.map { "\(VividChartFormat.number($0, decimals: 1)) kg" } ?? "—", theme: theme)
                ChartMetric(label: "Change", value: stats.change.map { "\(VividChartFormat.signed($0)) kg" } ?? "—", theme: theme, emphasized: true)
            }
        }
        .padding(16).background(theme.card, in: RoundedRectangle(cornerRadius: theme.cornerRadius))
        .onChange(of: period) { _, _ in selectedDate = nil }
        .animation(style.animated && !reduceMotion ? .easeInOut(duration: 0.35) : nil, value: period)
    }
}
#endif
