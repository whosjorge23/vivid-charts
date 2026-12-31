import XCTest
@testable import VividCharts

final class CustomizationTests: XCTestCase {
    private let locale = Locale(identifier: "en_US")
    private let categories = [VividCategory("Web", value: -2.5), .init("Retail", value: 0), .init("App", value: 5)]

    func testCategoryOrderAndCaptions() {
        let series = CategorySeries(categories, metric: .init("Revenue"))
        XCTAssertEqual(series.points.map(\.value), [-2.5, 0, 5])
        XCTAssertEqual(series.points.map { series.metric.xLabel?($0, locale) }, ["Web", "Retail", "App"])
    }

    func testSignedScales() {
        let points = CategorySeries(categories, metric: .init("Revenue")).points
        let axis = VividChartAxis.automatic(points, includeZero: true, goal: -8)
        XCTAssertLessThanOrEqual(axis.lower, -8)
        XCTAssertGreaterThanOrEqual(axis.upper, 5)
        XCTAssertLessThan(axis.fraction(for: -2.5), axis.fraction(for: 0))
        XCTAssertGreaterThan(axis.fraction(for: 5), axis.fraction(for: 0))
        for value in [0, -1, 0.002, Double.greatestFiniteMagnitude] {
            let axis = VividChartAxis.automatic([.init(date: .now, value: value)])
            XCTAssertLessThan(axis.lower, axis.upper)
            XCTAssertTrue(axis.ticks.allSatisfy(\.isFinite))
            XCTAssertTrue(axis.fraction(for: value).isFinite)
        }
    }

    func testSignedHeatmap() {
        XCTAssertEqual(DistributionData.levels([-20, -4, 0, 6, 12, .nan], count: 4, domain: -10...10),
                       [0, 1, 2, 3, 3, 0])
    }

    func testDomainAndFormatters() {
        var metric = VividMetric("Temperature", unit: "°C", spokenUnit: "degrees", decimals: 1)
        metric.domain = -10...10
        XCTAssertEqual(metric.axis([]).ticks, [-10, -5, 0, 5, 10])
        XCTAssertEqual(metric.axis([], goal: 12).upper, 12)
        XCTAssertEqual(metric.value(0, locale: locale), "0.0 °C")
        XCTAssertEqual(metric.value(0, locale: locale, spoken: true), "0.0 degrees")
        metric.valueLabel = { number, _ in number < 0 ? "Cold" : "Warm" }
        metric.axisLabel = { _, _ in "Tick" }
        XCTAssertEqual(metric.value(-1, locale: locale), "Cold")
        XCTAssertEqual(metric.tick(1, step: 1, locale: locale), "Tick")
    }
}

#if os(iOS) && canImport(SwiftUI)
import SwiftUI

extension CustomizationTests {
    @MainActor
    func testCategoryBinding() {
        var index: Int? = 8
        let series = CategorySeries(categories, metric: .init("Sales"))
        let selection = series.selection(Binding(get: { index }, set: { index = $0 }))
        XCTAssertNil(selection?.wrappedValue)
        selection?.wrappedValue = series.points[1].date
        XCTAssertEqual(index, 1)
        selection?.wrappedValue = nil
        XCTAssertNil(index)
    }

    @MainActor
    func testCustomChartRendering() {
        let style = VividChartStyle(animated: false, showAreaFill: false, smoothLine: false,
                                    showLegend: false, ringWidthRatio: 0.2, cellSpacingRatio: 0.1)
        let metric = VividMetric("Sales", unit: "€")
        let charts = [
            AnyView(VividRoundedBarChart(categories: categories, metric: metric, goal: -1, style: style)),
            AnyView(VividSmoothAreaChart(categories: categories, metric: metric, style: style)),
            AnyView(VividHeatmapChart(values: [0, 2, 4, 6], rows: 2, colors: [.gray, .blue], style: style, metric: metric)),
            AnyView(VividDonutChart(segments: [.init("Web", value: 1, color: .blue)], style: style))
        ]
        for chart in charts {
            let renderer = ImageRenderer(content: chart.frame(width: 320, height: 200))
            XCTAssertNotNil(renderer.uiImage)
        }
    }
}
#endif
