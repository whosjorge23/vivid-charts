import XCTest
@testable import VividCharts

final class StrengthTests: XCTestCase {
    private let date = Date(timeIntervalSince1970: 1_700_000_000)

    func testEstimateAndSingle() throws {
        let set = VividStrengthSet(date: date, kilograms: 20, reps: 8)
        XCTAssertEqual(try XCTUnwrap(set.estimatedOneRepMax), 25.333333, accuracy: 0.00001)
        XCTAssertEqual(VividStrengthSet(date: date, kilograms: 20, reps: 1).estimatedOneRepMax, 20)
    }

    func testDailyBestDependsOnMetric() {
        let sets = [VividStrengthSet(date: date, kilograms: 30, reps: 10),
                    VividStrengthSet(date: date, kilograms: 35, reps: 1)]
        let estimates = VividChartData.strength(sets, period: .week, endingAt: date)
        XCTAssertEqual(estimates.count, 7)
        XCTAssertEqual(estimates.compactMap(\.value), [40])
        XCTAssertEqual(VividChartData.strength(sets, period: .month, metric: .load,
                                               endingAt: date).compactMap(\.value), [35])
    }

    func testMissingInvalidAndOutOfRangeSets() {
        let sets = [VividStrengthSet(date: date, kilograms: .nan, reps: 2),
                    VividStrengthSet(date: date, kilograms: -10, reps: 5),
                    VividStrengthSet(date: date, kilograms: 10, reps: 0),
                    VividStrengthSet(date: date.addingTimeInterval(1), kilograms: 10, reps: 5),
                    VividStrengthSet(date: date.addingTimeInterval(-400 * 86400), kilograms: 10, reps: 3)]
        let days = VividChartData.strength(sets, period: .year, endingAt: date)
        XCTAssertEqual(days.count, 365)
        XCTAssertTrue(days.compactMap(\.value).isEmpty)
    }
}
