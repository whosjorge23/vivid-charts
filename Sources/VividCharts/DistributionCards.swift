#if os(iOS) && canImport(SwiftUI)
import SwiftUI

/// Supply non-overlapping shares, with fiber excluded from carbs.
public struct VividMacronutrientsCard: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.colorScheme) private var scheme
    @Environment(\.locale) private var locale
    private let carbs, protein, fats, fiber, calories: Double
    private let style: VividChartStyle
    private let theme: VividChartTheme?

    private let carbsColor, proteinColor, fatsColor, fiberColor: Color?

    /// Each omitted color follows the original light and dark palettes.
    public init(carbs: Double, protein: Double, fats: Double, fiber: Double,
                calories: Double, theme: VividChartTheme? = nil,
                carbsColor: Color? = nil, proteinColor: Color? = nil,
                fatsColor: Color? = nil, fiberColor: Color? = nil, style: VividChartStyle = .init()) {
        self.carbs = carbs
        self.protein = protein
        self.fats = fats
        self.fiber = fiber
        self.calories = calories
        self.carbsColor = carbsColor
        self.proteinColor = proteinColor
        self.fatsColor = fatsColor
        self.fiberColor = fiberColor
        self.style = style
        self.theme = theme
    }

    func segments(for scheme: ColorScheme, labels: VividChartLabels) -> [VividDonutSegment] {
        let dark = scheme == .dark
        return [
            .init(labels.carbs, value: carbs,
                  color: carbsColor ?? (dark ? Color(red: 0.67, green: 0.60, blue: 1) : .indigo)),
            .init(labels.protein, value: protein,
                  color: proteinColor ?? (dark ? Color(red: 0.31, green: 0.87, blue: 0.65)
                                                : Color(red: 0, green: 0.58, blue: 0.42))),
            .init(labels.fats, value: fats,
                  color: fatsColor ?? (dark ? Color(red: 1, green: 0.71, blue: 0.38) : .orange)),
            .init(labels.fiber, value: fiber, color: fiberColor ?? .pink)
        ]
    }

    public var body: some View {
        let palette = theme ?? .standard(for: scheme)
        VStack(alignment: .leading, spacing: 18) {
            Text(copy.macronutrients).textCase(.uppercase).font(.headline).foregroundStyle(palette.secondaryText)
            VividDonutChart(
                segments: segments(for: scheme, labels: copy),
                centerText: VividChartFormat(locale: locale, copy: copy).number(calories),
                unit: copy.kcal, theme: theme, style: style
            )
        }
        .distributionCard(theme: palette)
    }
}

public struct VividWorkoutActivityCard: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.colorScheme) private var scheme
    private let values: [Double]
    private let rows: Int
    private let labels: [String]
    private let style: VividChartStyle
    private let theme: VividChartTheme?

    private let colors: [Color]

    public init(values: [Double], rows: Int = 5, labels: [String] = [], theme: VividChartTheme? = nil,
                colors: [Color] = [], style: VividChartStyle = .init()) {
        self.colors = colors
        self.values = values
        self.rows = rows
        self.labels = labels
        self.style = style
        self.theme = theme
    }

    public var body: some View {
        let palette = theme ?? .standard(for: scheme)
        VStack(alignment: .leading, spacing: 10) {
            Text(copy.workoutActivity).textCase(.uppercase).font(.headline).foregroundStyle(palette.secondaryText)
            Text(copy.activeDays(values.filter { $0.isFinite && $0 > 0 }.count)).font(.largeTitle.bold())
            VividHeatmapChart(values: values, rows: rows, colors: colors, labels: labels, theme: palette, style: style)
        }
        .distributionCard(theme: palette)
    }
}

private extension View {
    func distributionCard(theme: VividChartTheme) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cornerRadius))
    }
}
#endif
