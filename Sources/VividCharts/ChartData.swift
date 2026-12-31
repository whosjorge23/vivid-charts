import Foundation

/// Rolling calendar-day windows, inclusive of the reference day.
public enum VividChartPeriod: String, CaseIterable, Identifiable, Sendable {
    case week = "1W", twoWeeks = "2W", month = "1M", threeMonths = "3M"
    public var id: String { rawValue }
    public var dayCount: Int {
        switch self {
        case .week: return 7
        case .twoWeeks: return 14
        case .month: return 30
        case .threeMonths: return 90
        }
    }
}

/// Calories are additive within a calendar day. Supply either meal entries or one daily total, not both.
public struct VividCalorieEntry: Equatable, Sendable {
    public let date: Date
    public let kcal: Double
    public init(date: Date, kcal: Double) { self.date = date; self.kcal = kcal }
}

/// When multiple measurements exist on one day, the latest measurement is used.
public struct VividWeightEntry: Equatable, Sendable {
    public let date: Date
    public let kilograms: Double
    public init(date: Date, kilograms: Double) { self.date = date; self.kilograms = kilograms }
}

/// A plotted day or bucket. nil means no logged data; zero is a real measurement.
public struct VividChartPoint: Identifiable, Equatable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let endDate: Date
    public let value: Double?
    public init(date: Date, endDate: Date? = nil, value: Double?) {
        self.date = date
        self.endDate = endDate ?? date
        self.value = value.flatMap { $0.isFinite ? $0 : nil }
    }
}

public struct VividCalorieStats: Equatable, Sendable {
    public let total: Double
    public let average: Double?
    public let highest: Double?
    public let lowest: Double?
    public let goalDays: Int
    public let loggedDays: Int
    public let windowDays: Int
}

public struct VividCalorieSeries: Equatable, Sendable {
    public let daily: [VividChartPoint]
    /// For 3M, consecutive seven-day buckets (last bucket may be shorter), averaged over logged days.
    public let points: [VividChartPoint]
    public let stats: VividCalorieStats
    public let isAggregated: Bool
}

public struct VividWeightStats: Equatable, Sendable {
    public let latest: Double?
    public let average: Double?
    public let lowest: Double?
    public let highest: Double?
    public let change: Double?
}

public enum VividChartData {
    public static func days(for period: VividChartPeriod, endingAt referenceDate: Date,
                            calendar: Calendar = .current) -> [Date] {
        let end = calendar.startOfDay(for: referenceDate)
        return (0..<period.dayCount).reversed().compactMap {
            calendar.date(byAdding: .day, value: -$0, to: end).map { calendar.startOfDay(for: $0) }
        }
    }

    public static func calories(_ entries: [VividCalorieEntry], period: VividChartPeriod,
                                endingAt referenceDate: Date = .now, goal: Double,
                                calendar: Calendar = .current) -> VividCalorieSeries {
        let dates = days(for: period, endingAt: referenceDate, calendar: calendar)
        let dateSet = Set(dates)
        var totals: [Date: Double] = [:]
        for entry in entries where entry.kcal.isFinite && entry.kcal >= 0 && entry.date <= referenceDate {
            let day = calendar.startOfDay(for: entry.date)
            guard dateSet.contains(day) else { continue }
            let sum = (totals[day] ?? 0) + entry.kcal
            if sum.isFinite { totals[day] = sum }
        }
        let daily = dates.map { VividChartPoint(date: $0, value: totals[$0]) }
        let values = daily.compactMap(\.value)
        let total = values.reduce(0, +)
        let validGoal = goal.isFinite && goal > 0
        let stats = VividCalorieStats(total: total, average: values.isEmpty ? nil : total / Double(values.count),
                                    highest: values.max(), lowest: values.min(),
                                    goalDays: validGoal ? values.filter { $0 >= goal }.count : 0,
                                    loggedDays: values.count, windowDays: dates.count)
        let aggregate = period == .threeMonths
        let points: [VividChartPoint] = aggregate ? stride(from: 0, to: daily.count, by: 7).map { start in
            let slice = daily[start..<min(start + 7, daily.count)]
            let logged = slice.compactMap(\.value)
            return VividChartPoint(date: slice.first!.date, endDate: slice.last!.date,
                                 value: logged.isEmpty ? nil : logged.reduce(0, +) / Double(logged.count))
        } : daily
        return VividCalorieSeries(daily: daily, points: points, stats: stats, isAggregated: aggregate)
    }

    public static func weight(_ entries: [VividWeightEntry], period: VividChartPeriod,
                              endingAt referenceDate: Date = .now,
                              calendar: Calendar = .current) -> [VividChartPoint] {
        let dates = days(for: period, endingAt: referenceDate, calendar: calendar)
        let dateSet = Set(dates)
        var latest: [Date: VividWeightEntry] = [:]
        for entry in entries where entry.kilograms.isFinite && entry.kilograms > 0 && entry.date <= referenceDate {
            let day = calendar.startOfDay(for: entry.date)
            guard dateSet.contains(day) else { continue }
            if latest[day].map({ $0.date <= entry.date }) ?? true { latest[day] = entry }
        }
        return dates.map { VividChartPoint(date: $0, value: latest[$0]?.kilograms) }
    }

    public static func weightStats(_ points: [VividChartPoint]) -> VividWeightStats {
        let values = points.sorted { $0.date < $1.date }.compactMap(\.value)
        let change: Double? = values.count >= 2 ? values.last! - values.first! : nil
        return VividWeightStats(latest: values.last, average: values.isEmpty ? nil : values.reduce(0, +) / Double(values.count),
                              lowest: values.min(), highest: values.max(), change: change)
    }
}

/// Nice, finite axis bounds. Bar charts always start at zero; weight charts use a local domain.
public struct VividChartAxis: Equatable, Sendable {
    public let lower: Double
    public let upper: Double
    public let step: Double
    public var ticks: [Double] {
        let rawCount = ((upper - lower) / step).rounded()
        guard rawCount.isFinite, rawCount >= 0, rawCount <= 100 else { return [lower, upper] }
        let count = Int(rawCount)
        return (0...count).map { min(upper, lower + Double($0) * step) }
    }

    public static func calories(_ points: [VividChartPoint], goal: Double? = nil) -> Self {
        let maxValue = max(points.compactMap(\.value).filter { $0 >= 0 }.max() ?? 0,
                           goal.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0)
        let top = maxValue > 0 ? max(100, maxValue * 1.12) : 3000
        let step = niceStep(top / 4)
        let upper = ceil(top / step) * step
        guard upper.isFinite, upper > 0 else { return Self(lower: 0, upper: maxValue, step: maxValue / 4) }
        return Self(lower: 0, upper: upper, step: step)
    }

    public static func weight(_ points: [VividChartPoint]) -> Self {
        let values = points.compactMap(\.value).filter { $0 > 0 }
        guard let lo = values.min(), let hi = values.max() else { return Self(lower: 0, upper: 1, step: 0.25) }
        let mid = lo + (hi - lo) / 2
        let span = max(hi - lo, max(1.0, mid * 1e-12))
        let padded = span * 0.65
        let step = niceStep(padded * 2 / 4)
        let lower = max(0, floor((mid - padded) / step) * step)
        let upper = max(lower + step, ceil((mid + padded) / step) * step)
        guard lower.isFinite, upper.isFinite, upper > lower else { return Self(lower: 0, upper: hi, step: hi / 4) }
        return Self(lower: lower, upper: upper, step: step)
    }

    public func fraction(for value: Double) -> Double {
        guard value.isFinite, upper > lower else { return 0 }
        if !(upper - lower).isFinite {
            return min(1, max(0, (value / 2 - lower / 2) / (upper / 2 - lower / 2)))
        }
        return min(1, max(0, (value - lower) / (upper - lower)))
    }

    static func niceStep(_ raw: Double) -> Double {
        guard raw.isFinite, raw > 0 else { return 1 }
        let power = pow(10, floor(log10(raw)))
        let scaled = raw / power
        let factor = [1.0, 2, 2.5, 5, 10].first { $0 >= scaled } ?? 10
        return factor * power
    }
}
