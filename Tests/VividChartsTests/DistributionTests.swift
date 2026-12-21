import XCTest
@testable import VividCharts

final class DistributionTests: XCTestCase {
    func testMacroShares() {
        let shares = DistributionData.fractions([45, 30, 25])
        for (actual, expected) in zip(shares, [0.45, 0.30, 0.25]) {
            XCTAssertEqual(actual, expected, accuracy: 1e-10)
        }
    }

    func testEmptyAndInvalidShares() {
        XCTAssertEqual(DistributionData.fractions([]), [])
        XCTAssertEqual(DistributionData.fractions([0, -1, .nan, .infinity]), [0, 0, 0, 0])
        XCTAssertEqual(DistributionData.fractions([.greatestFiniteMagnitude, .greatestFiniteMagnitude]), [0.5, 0.5])
    }

    func testActivityScale() {
        XCTAssertEqual(DistributionData.levels([0, 1, 10, 11, 30], count: 4), [0, 1, 1, 2, 3])
        XCTAssertEqual(DistributionData.levels([.nan, .infinity, -1, 0], count: 4), [0, 0, 0, 0])
    }
}

final class ChartLabelsTests: XCTestCase {
    func testItalianAndOverrides() {
        var labels = VividChartLabels.localized(for: Locale(identifier: "it_IT"))
        XCTAssertEqual(labels.fiber, "Fibre")
        XCTAssertEqual(labels.activeDays(1), "1 giorno")
        XCTAssertEqual(labels.activeDays(24), "24 giorni")
        XCTAssertEqual(labels.period(.twoWeeks), "2S")
        labels.less = "Min"
        labels.day = { "D\($0)" }
        XCTAssertEqual(labels.less, "Min")
        XCTAssertEqual(labels.day(5), "D5")
    }

    func testEnglishFallback() {
        let labels = VividChartLabels.localized(for: Locale(identifier: "fr_FR"))
        XCTAssertEqual(labels.fiber, "Fiber")
        XCTAssertEqual(labels.activeDays(1), "1 day")
        XCTAssertEqual(labels.period(.week), "1W")
    }
}

extension ChartLabelsTests {
    func testHostAppCanSupplyItsOwnLanguage() {
        var labels = VividChartLabels()
        labels.fiber = "Fibres"
        labels.workoutActivity = "Entraînement"
        labels.loggedDays = { "Sur \($1) jours, \($0) enregistrés" }
        labels.activeDays = { $0 == 1 ? "1 jour" : "\($0) jours" }
        labels.week = "1 sem."
        XCTAssertEqual(labels.fiber, "Fibres")
        XCTAssertEqual(labels.loggedDays(2, 7), "Sur 7 jours, 2 enregistrés")
        XCTAssertEqual(labels.activeDays(1), "1 jour")
        XCTAssertEqual(labels.activeDays(24), "24 jours")
        XCTAssertEqual(labels.period(.week), "1 sem.")
    }
}
