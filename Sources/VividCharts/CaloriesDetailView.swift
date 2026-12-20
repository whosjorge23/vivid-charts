#if os(iOS) && canImport(SwiftUI)
import SwiftUI

/// Present in a SwiftUI sheet. All statistics are calculated from daily data, not plotted buckets.
public struct VividCaloriesDetailView: View {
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
                Text("Calories").font(.title2.bold())
                Spacer()
                Button {
                    if let onClose { onClose() } else { dismiss() }
                } label: {
                    Image(systemName: "xmark").font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.secondaryText).frame(width: 44, height: 44)
                        .background(theme.tile, in: Circle())
                }.buttonStyle(.plain).accessibilityLabel("Close calories details")
            }.padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VividChartPeriodSelector(selection: $period)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("DAILY AVERAGE").font(.caption.weight(.semibold)).foregroundStyle(theme.secondaryText)
                        HStack(alignment: .firstTextBaseline) {
                            ChartHeadline(value: VividChartFormat.number(series.stats.average), unit: "kcal", theme: theme)
                            Spacer(minLength: 4)
                            if validGoal, let average = series.stats.average {
                                Text("\(VividChartFormat.number(average / goal * 100))% of goal")
                                    .font(.caption.weight(.semibold)).foregroundStyle(theme.highlight)
                            }
                        }
                        Text("\(series.stats.loggedDays) of \(series.stats.windowDays) days logged")
                            .font(.caption).foregroundStyle(theme.secondaryText)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(active.map { VividChartFormat.dateRange($0, calendar: calendar) } ?? "No data")
                                    .font(.caption).foregroundStyle(theme.secondaryText)
                                Text(active?.value.map { "\(VividChartFormat.number($0)) kcal" } ?? "—")
                                    .font(.title3.bold().monospacedDigit()).foregroundStyle(theme.highlight)
                                    .contentTransition(.numericText())
                            }
                            Spacer(minLength: 4)
                            if validGoal { Text("Goal: \(VividChartFormat.number(goal))").font(.caption).foregroundStyle(theme.secondaryText) }
                        }
                        if series.isAggregated {
                            Text("7-day buckets · average kcal per logged day").font(.caption2).foregroundStyle(theme.secondaryText)
                        }
                        VividRoundedBarChart(points: series.points, goal: goal, selection: $selectedDate, calendar: calendar,
                                           theme: theme, style: style)
                            .frame(height: min(chartHeight, 350))
                        Text("Tap or drag to explore values").font(.caption2).foregroundStyle(theme.secondaryText)
                            .frame(maxWidth: .infinity)
                    }.padding(15).background(theme.card, in: RoundedRectangle(cornerRadius: theme.cornerRadius))
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        tile("Total calories", value: series.stats.loggedDays > 0 ? VividChartFormat.number(series.stats.total) : "—", icon: "flame.fill", color: .orange)
                        tile("Goal reached", value: validGoal && series.stats.loggedDays > 0 ? "\(series.stats.goalDays)/\(series.stats.loggedDays)" : "—", icon: "target", color: theme.accent)
                        tile("Highest intake", value: VividChartFormat.number(series.stats.highest), icon: "arrow.up.right", color: theme.accent)
                        tile("Lowest intake", value: VividChartFormat.number(series.stats.lowest), icon: "arrow.down.right", color: theme.secondaryText)
                    }
                    Text("Averages and goal counts include logged days only. Today's entry may be incomplete.")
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
