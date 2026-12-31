# VividCharts

![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange) ![iOS 17+](https://img.shields.io/badge/iOS-17%2B-blue) ![License MIT](https://img.shields.io/badge/License-MIT-green) ![Dependencies 0](https://img.shields.io/badge/Dependencies-0-green)

Customizable, lightweight native SwiftUI charts for time series, categories, proportions and intensity maps. Built with SwiftUI shapes, paths and gradients, without third-party dependencies or Swift Charts.

**Release status:** initial development release (0.1.0 planned).

## Features

- Rounded bar charts with optional goal lines
- Smooth area charts with dynamic axes
- Strength progression with daily best loads, estimated one-rep max (1RM) and a period record
- Donut charts with a center caption and percentage legend
- Activity heatmaps with configurable rows and intensity colors
- Interactive selection, tooltips and haptic feedback
- Vivid Apps colors with adaptive light and dark themes and configurable styles
- Period selection, calorie and weight cards, and a calorie detail sheet
- VoiceOver and Reduce Motion support
- Missing-data handling

## Requirements

- iOS 17 or later
- Xcode 15 or later / Swift 5.9+

## Installation

In Xcode, choose **File → Add Package Dependencies…** and enter `https://github.com/whosjorge23/vivid-charts.git`. Select the `main` branch until version 0.1.0 is tagged. Add the `VividCharts` product to your app target.

In a Swift package manifest, add this dependency to the package's `dependencies` array.

```swift
.package(url: "https://github.com/whosjorge23/vivid-charts.git", branch: "main")
```

Add `.product(name: "VividCharts", package: "vivid-charts")` to the consuming target's dependencies. Once version 0.1.0 is tagged, replace `branch: "main"` with `from: "0.1.0"`. For local development, choose **Add Local…** and select the directory containing `Package.swift`.

## Quick start

```swift
import SwiftUI
import VividCharts

struct Example: View {
    @State private var selected: Int?

    var body: some View {
        VividRoundedBarChart(
            categories: [
                VividCategory("Web", value: 1250),
                VividCategory("Retail", value: -320),
                VividCategory("App", value: 820)
            ],
            metric: VividMetric("Net revenue", unit: "€", decimals: 2),
            selection: $selected,
            style: VividChartStyle(barCornerRadius: 4, showBarTracks: false)
        )
        .frame(height: 220)
    }
}
```

Use `categories:` for ordered labels or `points:` for dated observations. Both bar and area charts support signed values, custom units, localized formatters and optional selection bindings. See the [integration guide](GUIDE.md#customize-a-chart-for-your-app) for axis ranges, tooltips, VoiceOver, line styles and legends.

The fitness cards and strength tracker are optional examples of domain-specific components.

## Strength progression

```swift
let sets = [
    VividStrengthSet(date: .now, kilograms: 20, reps: 8)
]

VividStrengthProgressionChart(sets: sets, exercise: "Dumbbell curl", period: .month)
```

Use one exercise per chart. Tap the metric name to switch between estimated 1RM and actual load. The dotted line marks the best value in the selected period. See the [calculation details](GUIDE.md#strength-progression).

## Donut and heatmap charts

```swift
VividDonutChart(segments: [
    .init("Carbs", value: 40, color: .indigo),
    .init("Protein", value: 30, color: .mint),
    .init("Fats", value: 25, color: .orange),
    .init("Fiber", value: 5, color: .pink)
], centerText: 2850.formatted(), unit: "kcal")

VividHeatmapChart(values: [0, 1, 3, 0, 2, 3, 1, 0, 2, 1], rows: 2)
```

## Adaptive cards and localization

```swift
VStack {
    VividMacronutrientsCard(carbs: 40, protein: 30, fats: 25, fiber: 5, calories: 2850)
    VividWorkoutActivityCard(values: [0, 1, 3, 0, 2, 3, 1, 0, 2, 1], rows: 2)
}
.environment(\.locale, Locale(identifier: "it_IT"))
```

Both cards follow light and dark mode. To change individual ring and legend colors, pass any combination of `carbsColor`, `proteinColor`, `fatsColor` and `fiberColor` to `VividMacronutrientsCard`. Omitted colors keep their adaptive defaults. Use mutually exclusive shares for the donut, excluding fiber from the carbohydrate share. Write your own labels in any language with `.vividChartLanguage(locale) { labels in ... }`. English and Italian defaults are included. See the [localization guide](GUIDE.md#localization).

## Demo and tests

Open `Demo/VividChartsDemo.xcodeproj`, choose the VividChartsDemo scheme and an iOS 17+ simulator, then run. The demo references the local package. Try the live controls for chart style, sample data, units, colors and labels. Open **Fitness cards and details** to see the same settings applied to cards. See the [demo guide](GUIDE.md#1-run-the-demo). Run tests with `xcodebuild test -scheme VividCharts -destination 'platform=iOS Simulator,name=iPhone 16'` from the repository root (adjust the simulator name to match your installation).

The [integration guide](GUIDE.md) contains detailed API examples and data semantics. See [Contributing](CONTRIBUTING.md) and [Changelog](CHANGELOG.md).

## License

MIT — Copyright (c) 2026 Giorgio Maria Giannotta. See [LICENSE](LICENSE).
