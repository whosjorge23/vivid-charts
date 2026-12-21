#if os(iOS) && canImport(SwiftUI)
import SwiftUI
import XCTest
@testable import VividCharts

final class ThemeTests: XCTestCase {
    func testVividAppsPalette() {
        let theme = VividChartTheme.standard(for: .dark)
        func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
            Color(red: r / 255, green: g / 255, blue: b / 255)
        }
        XCTAssertEqual(theme.card, rgb(28, 28, 30))
        XCTAssertEqual(theme.accent, rgb(32, 189, 165))
        XCTAssertEqual(theme.highlight, rgb(50, 217, 185))
        XCTAssertEqual(theme.gradientEnd, rgb(7, 87, 77))
    }

    @MainActor
    func testMacroColorOverrides() {
        let card = VividMacronutrientsCard(carbs: 40, protein: 30, fats: 25, fiber: 5, calories: 2850,
                                          carbsColor: .blue, proteinColor: .red, fatsColor: .cyan, fiberColor: .yellow)
        for scheme in [ColorScheme.light, .dark] {
            let segments = card.segments(for: scheme, labels: .localized(for: Locale(identifier: "it")))
            XCTAssertEqual(segments.map(\.color), [.blue, .red, .cyan, .yellow])
            XCTAssertEqual(segments.map(\.value), [40, 30, 25, 5])
            XCTAssertEqual(segments.last?.label, "Fibre")
        }
    }

    @MainActor
    func testSingleOverrideKeepsAdaptiveDefaults() {
        let card = VividMacronutrientsCard(carbs: 40, protein: 30, fats: 25, fiber: 5, calories: 2850,
                                          proteinColor: .blue)
        let light = card.segments(for: .light, labels: .init()).map(\.color)
        let dark = card.segments(for: .dark, labels: .init()).map(\.color)
        XCTAssertEqual(light, [.indigo, .blue, .orange, .pink])
        XCTAssertEqual(dark, [Color(red: 0.67, green: 0.60, blue: 1), .blue,
                              Color(red: 1, green: 0.71, blue: 0.38), .pink])
    }

    func testActivityPalettes() {
        for scheme in [ColorScheme.light, .dark] {
            let theme = VividChartTheme.standard(for: scheme)
            let levels = theme.activityColors(for: scheme)
            XCTAssertEqual(Set(levels).count, 4)
            XCTAssertEqual(levels.last, scheme == .dark ? theme.highlight : theme.gradientEnd)
        }
    }
}
#endif
