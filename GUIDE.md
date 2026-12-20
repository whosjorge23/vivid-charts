# VividCharts integration guide

VividCharts provides reusable SwiftUI components originally designed for the Trends screen and calorie details in Gym Bro. It draws charts with `GeometryReader`, `Path`, SwiftUI shapes and gradients. UIKit provides haptic feedback. The package uses no Swift Charts, web views or third-party libraries.

## Requirements

- iOS 17 or later
- Xcode 15 or later with Swift 5.9+
- No external dependencies, API keys or remote services

## 1. Run the demo

1. Clone the repository or extract the ZIP archive with its folder structure intact.
2. Open `Demo/VividChartsDemo.xcodeproj` in Xcode.
3. Choose the `VividChartsDemo` scheme and an iPhone simulator running iOS 17 or later.
4. Press **Run** (⌘R). The project already references the local package in the parent directory.
5. Tap the button next to Calories to open the detail sheet. Use the top-right menu to switch between System, Light and Dark. Find the previews in `Demo/VividChartsDemo/VividChartsDemoApp.swift`.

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
                selection: $selectedDate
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
            selection: $selectedDate
        )
        .frame(height: 200)
    }
}
```

Charts manage selection internally when you omit the optional `selection` binding. The binding holds the start date of the selected day or group of days. Set it to `nil` to restore the default highlight. Supply points with unique dates. Charts sort them chronologically and interpret a `nil` value in `VividChartPoint.value` as missing data.

## 3. Components

| Component | Purpose |
| --- | --- |
| `VividCaloriesCard` | Average, rounded gradient bars, dashed goal line and Today / Remaining summary |
| `VividWeightCard` | Latest weight, average, change, minimum, maximum and a smooth curve with gradient fill |
| `VividCaloriesDetailView` | Bottom sheet with a period picker, full-width chart, selection details and four metrics |
| `VividRoundedBarChart` | Standalone bar chart with tracks, a goal line and selection |
| `VividSmoothAreaChart` | Standalone area chart with a dynamic axis, marker and tooltip |
| `VividChartPeriodSelector` | 1W / 2W / 1M / 3M picker |
| `VividChartTheme` | Custom colors and light and dark palettes |
| `VividChartStyle` | Line width, corner radii, bar width, grid, tooltips, tracks, haptics and animations |
| `VividChartData` / `VividChartAxis` | Aggregation, statistics and axis calculations independent of the UI |

## 4. Customize appearance and interaction

The default dark palette uses `#1C1C1E` for cards, `#20BDA5` for accents, `#32D9B9` for highlights and `#07574D` for gradient ends. Light mode uses light surfaces and darker greens for contrast. Components follow the app's `colorScheme` automatically.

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

## 5. How charts interpret data

- Rolling windows include the reference day. The 1W, 2W, 1M and 3M options span 7, 14, 30 and 90 days respectively, regardless of calendar month boundaries.
- In the 3M calorie view, each bar averages logged days within a consecutive seven-day group. The last group may be shorter. The sheet explains the grouping. Statistics use individual daily totals.
- Missing days are excluded from averages and goal attainment rates. A recorded zero counts as a logged day. Today's data may still be incomplete.
- The calorie axis starts at zero. The weight axis adds padding around the observed range and uses readable tick intervals to reveal small changes. The fill extends down to the axis minimum.
- The weight curve connects recorded measurements across gaps without adding synthetic values. Missing days show `No data` in the tooltip. Each cubic segment stays within the range of its endpoints to prevent overshoot.
- Date labels and numbers use the device locale. Interface text is in English. The package does not include a full String Catalog localization.
- The demo runs independently. Integrating the package into an existing app such as Gym Bro is a separate step.

## 6. Test and verify

Run the following command from the package root. Adjust the simulator name to match your installation.

```sh
xcodebuild test -scheme VividCharts -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

The 11 XCTest cases cover date ranges, aggregation, missing and invalid values, statistics, dynamic axes and daylight saving time. On Linux, `swift test` exercises only the Foundation logic. The UI components compile on iOS.

In Xcode, check the four previews, period changes, selection gestures in the sheet, missing data and both light and dark appearance. Check haptic feedback on a physical iPhone.

## Project structure

```text
VividCharts/
├── Package.swift
├── Sources/VividCharts/
│   ├── ChartData.swift
│   ├── ChartTheme.swift
│   ├── ChartSupport.swift
│   ├── RoundedBarChart.swift
│   ├── SmoothAreaChart.swift
│   ├── ChartCards.swift
│   └── CaloriesDetailView.swift
├── Tests/VividChartsTests/ChartDataTests.swift
├── Demo/
│   ├── VividChartsDemo.xcodeproj/
│   └── VividChartsDemo/
├── GUIDE.md
└── README.md
```
