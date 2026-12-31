# VividCharts integration guide

VividCharts provides reusable SwiftUI charts for dated observations, discrete categories, proportions and grids. It draws charts with `GeometryReader`, `Path`, SwiftUI shapes and gradients. UIKit provides haptic feedback. The package uses no Swift Charts, web views or third-party libraries.

## Requirements

- iOS 17 or later
- Xcode 15 or later with Swift 5.9+
- No external dependencies, API keys or remote services

## 1. Run the demo

1. Clone the repository or extract the ZIP archive with its folder structure intact.
2. Open `Demo/VividChartsDemo.xcodeproj` in Xcode.
3. Choose the `VividChartsDemo` scheme and an iPhone simulator running iOS 17 or later.
4. Press **Run** (⌘R). The project already references the local package in the parent directory.
5. Choose Bars, Area, Donut or Map. Scroll through the controls to change the preview. Tap Play on bars or areas to replay the entrance animation. Tap or drag over the plot to test selection and tooltips.
6. Open **Data** to edit sample categories and values, try dates, change segment colors or configure heatmap cells and levels. **VividMetric** controls units, formatting and ranges. **VividChartTheme** controls the shared colors and corner radius. The area controls also produce a straight line chart when smoothing and fill are off.
7. Open **Fitness cards and details** at the bottom for the strength, nutrition, activity and weight examples. Edit the exercise, goal, period and labels there. In dynamic labels, use `{1}` for the value and `{2}` for the total in `loggedDays`. Tap the button next to Calories to open the detail sheet and inspect sheet and tile colors.
8. Use the globe and appearance menus to change language and color scheme. The counterclockwise arrow resets the chart settings across all examples. Edits last for the current session. The demo source is in `Demo/VividChartsDemo/ChartStudio.swift`.

To run on a physical device, you may need to select your team under Signing & Capabilities and change the demo bundle identifier (`com.gymbro.charts.demo`).

## 2. Add the package to your app

1. Open your app project in Xcode and choose **File → Add Package Dependencies… → Add Local…**.
2. Select the `VividCharts` folder containing `Package.swift`.
3. Add the `VividCharts` product to your app target.
4. Import the module with `import VividCharts`.

Keep the local package in a stable location such as `Packages/VividCharts` in your app repository. The demo can remain a separate project.

### Replace existing cards

```swift
import SwiftUI
import VividCharts

struct TrendsCharts: View {
    let calories: [VividCalorieEntry]
    let weights: [VividWeightEntry]
    let calorieGoal: Double
    @State private var showCalories = false

    var body: some View {
        VStack(spacing: 16) {
            VividCaloriesCard(entries: calories, goal: calorieGoal) {
                showCalories = true
            }

            VividWeightCard(entries: weights, showsPeriodSelector: true)
        }
        .sheet(isPresented: $showCalories) {
            VividCaloriesDetailView(entries: calories, goal: calorieGoal)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }
}
```

If your screen already contains a `ScrollView`, place the cards inside it. The detail sheet has its own `ScrollView`.

### Connect your data

Map records from your storage layer to these two types. The package works independently of SwiftData, Core Data, Realm or your app's data model.

```swift
let calories = [
    VividCalorieEntry(date: .now, kcal: 2156)
]
let weights = [
    VividWeightEntry(date: .now, kilograms: 58.9)
]
```

- Each `VividCalorieEntry` contributes to the daily total. Supply **either individual meals or one total per day**. Supplying both counts calories twice.
- A `VividWeightEntry` records weight in kilograms. When several measurements fall on the same day, the latest one wins.
- `referenceDate` defaults to `.now`. For historical views or a specific time zone, pass the same reference date and `Calendar` to all components.
- `period` sets the initial range for a card or detail sheet. The built-in picker handles subsequent changes. To control the range externally, use the standalone charts with `VividChartData`.
- The demo uses sample values based on the December 20, 2026 mockups. It contains no records from the Gym Bro database.

### Customize a chart for your app

Use the same metric for a time series and a heatmap. The chart reads the locale from SwiftUI.

```swift
struct TemperatureHistory: View {
    let observations: [VividChartPoint]

    var body: some View {
        var temperature = VividMetric("Temperature", unit: "°C", spokenUnit: "degrees Celsius", decimals: 1)
        temperature.domain = -20...40
        temperature.axisLabel = { value, locale in
            value.formatted(.number.locale(locale)) + "°"
        }
        let style = VividChartStyle(lineWidth: 2, showAreaFill: false, smoothLine: false,
                                    cellSpacingRatio: 0.1, cellCornerRatio: 0.15)
        return VStack {
            VividSmoothAreaChart(points: observations, style: style, metric: temperature)
                .frame(height: 200)
            VividHeatmapChart(values: observations.map { $0.value ?? .nan }, rows: 7,
                              colors: [.blue, .cyan, .yellow, .orange, .red],
                              style: style, metric: temperature)
        }
    }
}
```

- Bars and areas accept negative values and zero. A supplied domain expands to include observations, the bar baseline and any goal. Heatmaps divide the domain into equal color intervals and clamp outliers to the end colors. Without a domain they use the activity scale described below.
- Set `valueLabel` to format the entire tooltip and spoken value, for example `metric.valueLabel = { value, locale in value.formatted(.currency(code: "EUR").locale(locale)) }`. Set `goalLabel` for the complete goal caption. Set `xLabel` to format a dated point on the axis, in the tooltip and in VoiceOver.
- For categories, pass `categories: [VividCategory("Basic", value: 30), .init("Pro", value: 70)]` and a metric. Labels replace dates and selection uses a zero-based optional integer index. Input order is preserved.
- Set `showLegend` for donuts and heatmaps. Adjust `ringWidthRatio` (0.02–0.30) and `ringMaxDiameter` in points. Heatmap spacing is a fraction of cell pitch (0–0.8), and corner radius is a fraction of cell width (0–0.5).
- Standalone bars and areas now default to unitless numbers. For the previous fitness units, pass `metric: labels.caloriesMetric` or `metric: labels.weightMetric` using `VividChartLabels.localized(for: locale)`. The fitness cards already supply these metrics.

### Use charts without cards

```swift
struct CaloriesChartOnly: View {
    let entries: [VividCalorieEntry]
    @State private var period: VividChartPeriod = .week
    @State private var selectedDate: Date?

    var body: some View {
        let series = VividChartData.calories(entries, period: period, goal: 2850)
        VStack {
            VividChartPeriodSelector(selection: $period)
            VividRoundedBarChart(
                points: series.points,
                goal: 2850,
                selection: $selectedDate,
                metric: VividChartLabels.localized(for: .current).caloriesMetric
            )
            .frame(height: 220)
        }
        .onChange(of: period) { _, _ in selectedDate = nil }
    }
}
```

The weight chart accepts daily points directly.

```swift
struct WeightChartOnly: View {
    let entries: [VividWeightEntry]
    @State private var selectedDate: Date?

    var body: some View {
        VividSmoothAreaChart(
            points: VividChartData.weight(entries, period: .month),
            selection: $selectedDate,
            metric: VividChartLabels.localized(for: .current).weightMetric
        )
        .frame(height: 200)
    }
}
```

Charts manage selection internally when you omit the optional `selection` binding. The binding holds the start date of the selected day or group of days. Set it to `nil` to restore the default highlight. Supply points with unique dates. Charts sort them chronologically and interpret a `nil` value in `VividChartPoint.value` as missing data.

### Show proportions and activity

Pass relative weights to `VividDonutChart` using `VividDonutSegment`. Small slices appear as circular dots when there is no room for a rounded arc. The percentage legend uses each positive finite weight divided by the total. For macronutrient calorie shares, supply calories per nutrient or percentages. The optional `centerText` and `unit` are independent of the weights.

Pass one value per observation to `VividHeatmapChart`. Cells fill from top to bottom, then left to right. The default five rows give a 14-column grid for 70 observations. Set `rows: 7` for weekly columns. Supply `labels` in the same order for VoiceOver. The first color represents zero, negative or nonfinite values. Positive values use the remaining colors in equal intervals up to the largest value. Supply at least two colors to override the default palette.

### Strength progression

Pass completed sets for a single exercise to `VividStrengthProgressionChart`. Use the optional `exercise` parameter to display a custom title. Choose the initial metric with `.load` or `.estimatedOneRepMax`. The segmented control selects rolling windows of 7, 30, 180 or 365 calendar days including the reference day. Sets after the reference instant are excluded.

For multi-rep sets, the [Epley formula](https://www.rcplondon.ac.uk/media/j1llw4ul/pr_faqs_v51_aug_2025.pdf#page=18) estimates 1RM as `kilograms * (1 + reps / 30.0)`. Singles use the recorded load. The estimate is a projection. Select the load metric to see weights actually lifted.

`VividChartData.strength` returns the highest valid value for each day. The chart connects recorded days across gaps and preserves their spacing. Tap or drag to inspect the nearest logged day. The headline shows the range of daily bests. The highlighted record is the maximum for the selected metric and period. Invalid loads, nonpositive rep counts and nonfinite estimates are ignored.

Customize the captions with `strengthProgression`, `strengthLoad`, `estimatedMax`, `periodRecord`, `week`, `month`, `sixMonths` and `year` on `VividChartLabels`.

## 3. Components

| Component | Purpose |
| --- | --- |
| `VividCaloriesCard` | Average, rounded gradient bars, dashed goal line and Today / Remaining summary |
| `VividWeightCard` | Latest weight, average, change, minimum, maximum and a smooth curve with gradient fill |
| `VividCaloriesDetailView` | Bottom sheet with a period picker, full-width chart, selection details and four metrics |
| `VividRoundedBarChart` | Standalone bar chart with tracks, a goal line and selection |
| `VividSmoothAreaChart` | Standalone area chart with a dynamic axis, marker and tooltip |
| `VividMacronutrientsCard` | Carbohydrates, protein, fat and fiber with total calories |
| `VividWorkoutActivityCard` | Active day count and intensity heatmap |
| `VividDonutChart` | Proportional ring with center text and percentage legend |
| `VividStrengthProgressionChart` | Daily strength history with a load or estimated 1RM selector and a period record |
| `VividHeatmapChart` | Activity grid with a low-to-high color scale |
| `VividChartPeriodSelector` | 1W / 2W / 1M / 3M picker |
| `VividChartTheme` | Custom colors and light and dark palettes |
| `VividChartStyle` | Line width, corner radii, bar width, grid, tooltips, tracks, haptics and animations |
| `VividChartData` / `VividChartAxis` | Aggregation, statistics and axis calculations independent of the UI |

## 4. Customize appearance and interaction

The default Vivid Apps dark palette uses `#1C1C1E` for cards, `#20BDA5` for accents, `#32D9B9` for highlights and `#07574D` for gradient ends. Light mode uses light surfaces and darker greens for contrast. Components follow the app's `colorScheme` automatically. The record banner uses a subtle gradient and a trophy icon. Heatmaps get brighter with activity in dark mode and darker with activity in light mode.

The macronutrient card keeps a separate multicolor palette for the ring and its legend. The host app can supply one or more SwiftUI colors, including named colors with light and dark variants from an asset catalog.

```swift
VividMacronutrientsCard(
    carbs: 40, protein: 30, fats: 25, fiber: 5, calories: 2850,
    carbsColor: .purple, proteinColor: .mint,
    fatsColor: .orange, fiberColor: .pink
)
```

Omit any color or pass `nil` to use its default. The `theme` parameter controls the card background, corner radius and heading color independently. For standalone donut charts, set the color on each `VividDonutSegment`.

Use `theme.activityColors(for: scheme)` for the four heatmap levels. Explicit segment colors and custom heatmap palettes take precedence.

```swift
struct CustomCaloriesCard: View {
    let entries: [VividCalorieEntry]
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        var theme = VividChartTheme.standard(for: scheme)
        theme.cornerRadius = 28
        theme.accent = Color(red: 0, green: 0.56, blue: 0.48)
        return VividCaloriesCard(
            entries: entries,
            goal: 2850,
            theme: theme,
            style: VividChartStyle(
                lineWidth: 3,
                barCornerRadius: 8,
                barWidthRatio: 0.72,
                showGrid: true,
                showTooltip: true,
                showBarTracks: true,
                haptics: true,
                animated: true
            )
        )
    }
}
```

Tap or drag horizontally to select a day. Selection triggers haptic feedback on supported devices. Charts support the VoiceOver adjustable action and respect Reduce Motion. Animations cover appearance, selection and period changes. The curve does not interpolate between datasets.

### Localization

Write labels directly in the host app. Apply the modifier to one chart, a stack of cards or the parent view. The locale controls number and date formatting and reading direction. English and Italian have built-in defaults. Other languages start with English text for any fields you leave unchanged.

```swift
VStack {
    VividMacronutrientsCard(carbs: 40, protein: 30, fats: 25, fiber: 5, calories: 2850)
    VividWorkoutActivityCard(values: [0, 1, 3, 0, 2, 3, 1, 0, 2, 1], rows: 2)
}
.vividChartLanguage(Locale(identifier: "fr_FR")) { labels in
    labels.macronutrients = "Macronutriments"
    labels.carbs = "Glucides"
    labels.protein = "Protéines"
    labels.fats = "Lipides"
    labels.fiber = "Fibres"
    labels.workoutActivity = "Entraînement"
    labels.activeDays = { $0 == 1 ? "1 jour" : "\($0) jours" }
    labels.less = "Moins"
    labels.more = "Plus"
    labels.day = { "Jour \($0)" }
    labels.noActivity = "Aucune activité"
    labels.noData = "Aucune donnée"
}
```

To reuse translations, create a `VividChartLabels` value per language and pass it to `.vividChartLanguage(locale, labels: labels)`. To keep the current locale and change only the text, use `.vividChartLabels(labels)`. The fields in [ChartLabels.swift](Sources/VividCharts/ChartLabels.swift) cover titles, units, periods, tooltips, summaries, empty states and VoiceOver. Dynamic labels accept closures for custom word order and plural forms. Pass segment names, center text, units and per-cell labels directly to standalone charts.

## 5. How charts interpret data

- Rolling windows include the reference day. The 1W, 2W, 1M and 3M options span 7, 14, 30 and 90 days respectively, regardless of calendar month boundaries.
- In the 3M calorie view, each bar averages logged days within a consecutive seven-day group. The last group may be shorter. The sheet explains the grouping. Statistics use individual daily totals.
- Missing days are excluded from averages and goal attainment rates. A recorded zero counts as a logged day. Today's data may still be incomplete.
- The calorie axis starts at zero. The weight axis adds padding around the observed range and uses readable tick intervals to reveal small changes. The fill extends down to the axis minimum.
- The weight curve connects recorded measurements across gaps without adding synthetic values. Missing days show `No data` in the tooltip. Each cubic segment stays within the range of its endpoints to prevent overshoot.
- Date labels and numbers follow the SwiftUI locale.
- The demo runs independently. Integrating the package into an existing app such as Gym Bro is a separate step.

## 6. Test and verify

Run the following command from the package root. Adjust the simulator name to match your installation.

```sh
xcodebuild test -scheme VividCharts -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

The XCTest cases cover signed scales, category selection, custom rendering, date ranges, aggregation, missing and invalid values, statistics, dynamic axes, daylight saving time, donut proportions, heatmap levels, strength estimates, localization and theme colors. On Linux, `swift test` exercises only the Foundation logic. The UI components compile on iOS.

In Xcode, check the four previews, period changes, selection gestures in the sheet, missing data and both light and dark appearance. Check haptic feedback on a physical iPhone.

## Project structure

```text
VividCharts/
├── Package.swift
├── Sources/VividCharts/
│   ├── ChartData.swift
│   ├── StrengthProgression.swift
│   ├── DistributionCharts.swift
│   ├── DistributionCards.swift
│   ├── ChartLabels.swift
│   ├── ChartTheme.swift
│   ├── ChartSupport.swift
│   ├── CategoryCharts.swift
│   ├── ChartMetricFormat.swift
│   ├── RoundedBarChart.swift
│   ├── SmoothAreaChart.swift
│   ├── ChartCards.swift
│   └── CaloriesDetailView.swift
├── Tests/VividChartsTests/
│   ├── ChartDataTests.swift
│   ├── DistributionTests.swift
│   ├── StrengthTests.swift
│   └── ThemeTests.swift
├── Demo/
│   ├── VividChartsDemo.xcodeproj/
│   └── VividChartsDemo/
├── GUIDE.md
└── README.md
```
