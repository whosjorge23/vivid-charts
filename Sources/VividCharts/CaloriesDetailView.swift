#if os(iOS) && canImport(SwiftUI)
import SwiftUI

/// Present in a SwiftUI sheet. All statistics are calculated from daily data, not plotted buckets.
public struct VividCaloriesDetailView: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.locale) private var locale
    private var format: VividChartFormat { .init(locale: locale, copy: copy) }
    private let entries: [VividCalorieEntry]
    private let goal: Double
    private let referenceDate: Date
    private let calendar: Calendar
    private let customTheme: VividChartTheme?
    private let style: VividChartStyle
    private let onClose: (() -> Void)?
    @State private var period: VividChartPeriod
    @State private var selectedDate: Date?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var chartHeight: CGFloat = 235

    public init(entries: [VividCalorieEntry], goal: Double, period: VividChartPeriod = .week,
                referenceDate: Date = .now, calendar: Calendar = .current, theme: VividChartTheme? = nil,
                style: VividChartStyle = .init(), onClose: (() -> Void)? = nil) {
        self.entries = entries; self.goal = goal; self.referenceDate = referenceDate; self.calendar = calendar
        self.customTheme = theme; self.style = style; self.onClose = onClose; _period = State(initialValue: period)
    }
    private var theme: VividChartTheme { customTheme ?? .standard(for: colorScheme) }
    private var validGoal: Bool { goal.isFinite && goal > 0 }
    public var body: some View {
        let series = VividChartData.calories(entries, period: period, endingAt: referenceDate, goal: goal, calendar: calendar)
        let active = series.points.first { $0.id == selectedDate } ?? series.points.last { $0.value != nil }
        VStack(spacing: 0) {
            HStack {
                Text(copy.calories).font(.title2.bold())
                Spacer()
                Button {
                    if let onClose { onClose() } else { dismiss() }
                } label: {
                    Image(systemName: "xmark").font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.secondaryText).frame(width: 44, height: 44)
                        .background(theme.tile, in: Circle())
                }.buttonStyle(.plain).accessibilityLabel(copy.closeDetails)
            }.padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VividChartPeriodSelector(selection: $period)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(copy.dailyAverage).font(.caption.weight(.semibold)).foregroundStyle(theme.secondaryText)
                        HStack(alignment: .firstTextBaseline) {
                            ChartHeadline(value: format.number(series.stats.average), unit: copy.kcal, theme: theme)
                            Spacer(minLength: 4)
                            if validGoal, let average = series.stats.average {
                                Text(copy.goalPercent(format.number(average / goal * 100)))
                                    .font(.caption.weight(.semibold)).foregroundStyle(theme.highlight)
                            }
                        }
                        Text(copy.loggedDays(series.stats.loggedDays, series.stats.windowDays))
                            .font(.caption).foregroundStyle(theme.secondaryText)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(active.map { format.dateRange($0, calendar: calendar) } ?? copy.noData)
                                    .font(.caption).foregroundStyle(theme.secondaryText)
                                Text(active?.value.map { "\(format.number($0)) \(copy.kcal)" } ?? copy.missing)
                                    .font(.title3.bold().monospacedDigit()).foregroundStyle(theme.highlight)
                                    .contentTransition(.numericText())
                            }
                            Spacer(minLength: 4)
                            if validGoal { Text(copy.goal(format.number(goal))).font(.caption).foregroundStyle(theme.secondaryText) }
                        }
                        if series.isAggregated {
                            Text(copy.bucketInfo).font(.caption2).foregroundStyle(theme.secondaryText)
                        }
                        VividRoundedBarChart(points: series.points, goal: goal, selection: $selectedDate, calendar: calendar,
                                           theme: theme, style: style, metric: copy.caloriesMetric)
                            .frame(height: min(chartHeight, 350))
                        Text(copy.explore).font(.caption2).foregroundStyle(theme.secondaryText)
                            .frame(maxWidth: .infinity)
                    }.padding(15).background(theme.card, in: RoundedRectangle(cornerRadius: theme.cornerRadius))
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        tile(copy.totalCalories, value: series.stats.loggedDays > 0 ? format.number(series.stats.total) : copy.missing, icon: "flame.fill", color: theme.highlight)
                        tile(copy.goalReached, value: validGoal && series.stats.loggedDays > 0 ? "\(series.stats.goalDays)/\(series.stats.loggedDays)" : copy.missing, icon: "target", color: theme.accent)
                        tile(copy.highestIntake, value: format.number(series.stats.highest), icon: "arrow.up.right", color: theme.accent)
                        tile(copy.lowestIntake, value: format.number(series.stats.lowest), icon: "arrow.down.right", color: theme.secondaryText)
                    }
                    Text(copy.note)
                        .font(.caption2).foregroundStyle(theme.secondaryText)
                }.padding(.horizontal, 20).padding(.bottom, 24)
            }.scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.sheet.ignoresSafeArea())
        .onChange(of: period) { _, _ in selectedDate = nil }
        .animation(style.animated && !reduceMotion ? .easeInOut(duration: 0.35) : nil, value: period)
    }
    private func tile(_ label: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).foregroundStyle(color).accessibilityHidden(true)
            Text(label).font(.caption).foregroundStyle(theme.secondaryText)
            Text(value).font(.title2.weight(.semibold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.65)
                .contentTransition(.numericText())
        }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
            .accessibilityElement(children: .combine)
    }
}
#endif
