import XCTest
@testable import VividCharts

final class ChartDataTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }
    private var reference: Date { calendar.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 15))! }
    private func day(_ offset: Int, hour: Int = 0) -> Date {
        let start = calendar.startOfDay(for: reference)
        return calendar.date(byAdding: .hour, value: hour, to: calendar.date(byAdding: .day, value: offset, to: start)!)!
    }

    func testPeriodLengthsAndEndDate() {
        for period in VividChartPeriod.allCases {
            let dates = VividChartData.days(for: period, endingAt: reference, calendar: calendar)
            XCTAssertEqual(dates.count, period.dayCount)
            XCTAssertEqual(dates.last, day(0))
            XCTAssertEqual(dates.first, day(1 - period.dayCount))
        }
    }
    func testCaloriesSumAndMissingVersusZero() {
        let entries = [VividCalorieEntry(date: day(-2, hour: 8), kcal: 1200), .init(date: day(-2, hour: 12), kcal: 1700),
                       .init(date: day(-1), kcal: 0), .init(date: day(0), kcal: 2156)]
        let result = VividChartData.calories(entries, period: .week, endingAt: reference, goal: 2850, calendar: calendar)
        XCTAssertNil(result.daily[3].value)
        XCTAssertEqual(result.daily[4].value, 2900)
        XCTAssertEqual(result.daily[5].value, 0)
        XCTAssertEqual(result.stats.total, 5056)
        XCTAssertEqual(result.stats.average!, 5056.0 / 3, accuracy: 0.001)
        XCTAssertEqual(result.stats.goalDays, 1)
        XCTAssertEqual(result.stats.loggedDays, 3)
        XCTAssertEqual(result.stats.lowest, 0)
        XCTAssertEqual(result.stats.highest, 2900)
    }
    func testInvalidAndFutureEntriesIgnored() {
        let entries = [VividCalorieEntry(date: day(-7), kcal: 1000), .init(date: day(1), kcal: 2000),
                       .init(date: day(0, hour: 20), kcal: 900), .init(date: day(-1), kcal: -.infinity),
                       .init(date: day(-1), kcal: -5), .init(date: day(-1), kcal: .nan)]
        let result = VividChartData.calories(entries, period: .week, endingAt: reference, goal: 2850, calendar: calendar)
        XCTAssertEqual(result.stats.loggedDays, 0)
        XCTAssertNil(result.stats.average)
        XCTAssertNil(result.stats.highest)
    }
    func testThreeMonthBucketsUseDailyAveragesAndDailyStats() {
        let entries = [VividCalorieEntry(date: day(-89), kcal: 2000), .init(date: day(-88), kcal: 3000),
                       .init(date: day(0), kcal: 3000)]
        let result = VividChartData.calories(entries, period: .threeMonths, endingAt: reference, goal: 2850, calendar: calendar)
        XCTAssertTrue(result.isAggregated)
        XCTAssertEqual(result.points.count, 13)
        XCTAssertEqual(result.points.first?.value, 2500)
        XCTAssertEqual(result.points.first?.endDate, day(-83))
        XCTAssertNil(result.points[1].value)
        XCTAssertEqual(result.points.last?.endDate, day(0))
        XCTAssertEqual(result.points.last?.value, 3000)
        XCTAssertEqual(result.stats.goalDays, 2)
        XCTAssertEqual(result.stats.average!, 8000.0 / 3, accuracy: 0.001)
    }
    func testWeightUsesLatestMeasurementAndKeepsGaps() {
        let entries = [VividWeightEntry(date: day(-2, hour: 18), kilograms: 58.4), .init(date: day(-2, hour: 8), kilograms: 58.3),
                       .init(date: day(0, hour: 9), kilograms: 58.9), .init(date: day(0, hour: 19), kilograms: 99),
                       .init(date: day(-1), kilograms: 0)]
        let points = VividChartData.weight(entries, period: .week, endingAt: reference, calendar: calendar)
        XCTAssertEqual(points[4].value, 58.4)
        XCTAssertNil(points[5].value)
        XCTAssertEqual(points[6].value, 58.9)
        let stats = VividChartData.weightStats(points)
        XCTAssertEqual(stats.change!, 0.5, accuracy: 0.0001)
        XCTAssertEqual(stats.average!, 58.65, accuracy: 0.0001)
        XCTAssertEqual(stats.latest, 58.9)
    }
    func testSingleWeightDoesNotInventChange() {
        let points = [VividChartPoint(date: day(0), value: 58.9)]
        XCTAssertNil(VividChartData.weightStats(points).change)
        let axis = VividChartAxis.weight(points)
        XCTAssertLessThan(axis.lower, 58.9)
        XCTAssertGreaterThan(axis.upper, 58.9)
        XCTAssertGreaterThan(axis.lower, 50)
    }
    func testWeightAxisShowsSmallChangesAndIncludesAllValues() {
        let points = [VividChartPoint(date: day(-1), value: 58.3), .init(date: day(0), value: 58.9)]
        let axis = VividChartAxis.weight(points)
        XCTAssertGreaterThan(axis.lower, 55)
        XCTAssertLessThan(axis.lower, 58.3)
        XCTAssertGreaterThan(axis.upper, 58.9)
        XCTAssertLessThan(axis.upper - axis.lower, 3)
        XCTAssertGreaterThan(axis.fraction(for: 58.9) - axis.fraction(for: 58.3), 0.2)
        XCTAssertEqual(axis.ticks.first, axis.lower)
        XCTAssertEqual(axis.ticks.last!, axis.upper, accuracy: 0.0001)
    }
    func testCalorieAxisStartsAtZeroAndIncludesGoal() {
        let points = [VividChartPoint(date: day(0), value: 2156)]
        let axis = VividChartAxis.calories(points, goal: 2850)
        XCTAssertEqual(axis.lower, 0)
        XCTAssertGreaterThan(axis.upper, 2850)
        XCTAssertEqual(axis.fraction(for: 0), 0)
        XCTAssertEqual(axis.fraction(for: axis.upper), 1)
        XCTAssertEqual(axis.fraction(for: -10), 0)
    }
    func testEmptyAxesAndInvalidGoalAreSafe() {
        let calorieAxis = VividChartAxis.calories([], goal: .nan)
        let weightAxis = VividChartAxis.weight([])
        XCTAssertGreaterThan(calorieAxis.upper, calorieAxis.lower)
        XCTAssertGreaterThan(weightAxis.upper, weightAxis.lower)
        XCTAssertFalse(calorieAxis.ticks.isEmpty)
        XCTAssertFalse(weightAxis.ticks.isEmpty)
        XCTAssertNil(VividChartData.weightStats([]).latest)
    }
    func testCalendarDaysAcrossDaylightSaving() {
        var local = calendar
        local.timeZone = TimeZone(identifier: "America/New_York")!
        let end = local.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 12))!
        let dates = VividChartData.days(for: .week, endingAt: end, calendar: local)
        XCTAssertEqual(dates.count, 7)
        XCTAssertTrue(dates.allSatisfy { local.component(.hour, from: $0) == 0 })
        XCTAssertTrue(zip(dates, dates.dropFirst()).contains { $1.timeIntervalSince($0) == 23 * 3600 })
    }
    func testExtremeFiniteValuesDoNotCrashAxisTicks() {
        let points = [VividChartPoint(date: day(0), value: .greatestFiniteMagnitude)]
        XCTAssertTrue(VividChartAxis.calories(points).ticks.allSatisfy(\.isFinite))
        XCTAssertTrue(VividChartAxis.weight(points).ticks.allSatisfy(\.isFinite))
    }
}
