import Foundation
import VividCharts

enum DemoData {
    static let calendar = Calendar(identifier: .gregorian)
    static let referenceDate = calendar.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 15))!
    static let strength: [VividStrengthSet] = [
        (308, 15.0, 8), (283, 15.0, 9), (251, 18.0, 8), (221, 17.5, 7),
        (190, 17.5, 6), (107, 18.0, 7), (72, 18.0, 8), (21, 19.0, 7),
        (5, 19.0, 9), (0, 20.0, 8)
    ].compactMap { offset, weight, reps in
        guard let date = calendar.date(byAdding: .day, value: -offset, to: referenceDate) else { return nil }
        return VividStrengthSet(date: date, kilograms: weight, reps: reps)
    }
    static let goal = 2850.0
    static let dates = VividChartData.days(for: .threeMonths, endingAt: referenceDate, calendar: calendar)
    static let calories: [VividCalorieEntry] = dates.enumerated().compactMap { index, day in
        let lastWeek: [Double] = [2905, 3100, 2840, 2930, 3040, 2600, 2156]
        if index >= dates.count - 7 { return VividCalorieEntry(date: day, kcal: lastWeek[index - (dates.count - 7)]) }
        if index % 19 == 0 { return nil }
        let pattern: [Double] = [2600, 2900, 2700, 3100, 2800, 2450, 2850, 3000, 2200]
        return VividCalorieEntry(date: day, kcal: pattern[index % pattern.count])
    }
    static let weights: [VividWeightEntry] = dates.enumerated().compactMap { index, day in
        let lastWeek: [Double] = [58.3, 58.4, 58.7, 58.8, 58.8, 58.9, 58.9]
        if index >= dates.count - 7 { return VividWeightEntry(date: day, kilograms: lastWeek[index - (dates.count - 7)]) }
        if index % 3 == 0 { return nil }
        let weight = 56.5 + Double(index) * 0.022 + Double(index % 5 - 2) * 0.08
        return VividWeightEntry(date: day, kilograms: (weight * 10).rounded() / 10)
    }
    // Five rows per column, with 24 active days across the 70-day window.
    static let workouts: [Double] = [
        0, 0, 3, 2, 0,   1, 0, 0, 0, 3,   2, 1, 0, 0, 0,   3, 0, 1, 0, 0,
        0, 3, 0, 0, 0,   0, 0, 3, 2, 0,   1, 0, 0, 0, 2,   2, 0, 0, 0, 3,
        3, 2, 0, 0, 0,   0, 0, 2, 0, 0,   0, 0, 3, 1, 0,   0, 0, 0, 3, 0,
        2, 0, 0, 0, 3,   0, 3, 0, 0, 0
    ]
}
