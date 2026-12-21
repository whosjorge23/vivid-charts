#if os(iOS) && canImport(SwiftUI)
import SwiftUI

/// Supply non-overlapping shares, with fiber excluded from carbs.
public struct VividMacronutrientsCard: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.colorScheme) private var scheme
    @Environment(\.locale) private var locale
    private let carbs, protein, fats, fiber, calories: Double
    private let theme: VividChartTheme?

    public init(carbs: Double, protein: Double, fats: Double, fiber: Double,
                calories: Double, theme: VividChartTheme? = nil) {
        self.carbs = carbs
        self.protein = protein
        self.fats = fats
        self.fiber = fiber
        self.calories = calories
        self.theme = theme
    }

    public var body: some View {
        let dark = scheme == .dark
        VStack(alignment: .leading, spacing: 18) {
            Text(copy.macronutrients).textCase(.uppercase).font(.headline).foregroundStyle(.secondary)
            VividDonutChart(segments: [
                .init(copy.carbs, value: carbs, color: dark ? Color(red: 0.67, green: 0.60, blue: 1) : .indigo),
                .init(copy.protein, value: protein, color: dark ? Color(red: 0.31, green: 0.87, blue: 0.65) : Color(red: 0, green: 0.58, blue: 0.42)),
                .init(copy.fats, value: fats, color: dark ? Color(red: 1, green: 0.71, blue: 0.38) : .orange),
                .init(copy.fiber, value: fiber, color: .pink)
            ], centerText: VividChartFormat(locale: locale, copy: copy).number(calories), unit: copy.kcal)
        }
        .distributionCard(theme: theme, scheme: scheme)
    }
}

public struct VividWorkoutActivityCard: View {
    @Environment(\.vividChartLabels) private var copy
    @Environment(\.colorScheme) private var scheme
    private let values: [Double]
    private let rows: Int
    private let labels: [String]
    private let theme: VividChartTheme?

    public init(values: [Double], rows: Int = 5, labels: [String] = [], theme: VividChartTheme? = nil) {
        self.values = values
        self.rows = rows
        self.labels = labels
        self.theme = theme
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(copy.workoutActivity).textCase(.uppercase).font(.headline).foregroundStyle(.secondary)
            Text(copy.activeDays(values.filter { $0.isFinite && $0 > 0 }.count)).font(.largeTitle.bold())
            VividHeatmapChart(values: values, rows: rows, labels: labels)
        }
        .distributionCard(theme: theme, scheme: scheme)
    }
}

private extension View {
    func distributionCard(theme: VividChartTheme?, scheme: ColorScheme) -> some View {
        let background = scheme == .dark ? Color(red: 0.08, green: 0.095, blue: 0.125) : Color(uiColor: .secondarySystemGroupedBackground)
        return frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(theme?.card ?? background, in: RoundedRectangle(cornerRadius: theme?.cornerRadius ?? 24))
    }
}
#endif
