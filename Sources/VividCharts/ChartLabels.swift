import Foundation

/// Override any caption or dynamic label before applying it to a view hierarchy.
public struct VividChartLabels {
    public init() {}

    public var calories = "Calories"
    public var strengthProgression = "Strength progression"
    public var estimatedMax = "Estimated 1RM"
    public var strengthLoad = "Weight lifted"
    public var periodRecord = "Period record"
    public var sixMonths = "6M"
    public var year = "1Y"
    public var weight = "Weight"
    public var dailyGoal = "Daily goal"
    public var today = "Today"
    public var remaining = "Remaining"
    public var lowest = "Lowest"
    public var highest = "Highest"
    public var change = "Change"
    public var closeDetails = "Close calories details"
    public var dailyAverage = "DAILY AVERAGE"
    public var loggedAverage = "Daily average · logged days"
    public var weeklyAverage = "7-day buckets · daily average"
    public var bucketInfo = "7-day buckets · average kcal per logged day"
    public var explore = "Tap or drag to explore values"
    public var totalCalories = "Total calories"
    public var goalReached = "Goal reached"
    public var highestIntake = "Highest intake"
    public var lowestIntake = "Lowest intake"
    public var note = "Averages and goal counts include logged days only. Today's entry may be incomplete."
    public var timeRange = "Time range"
    public var chartTimeRange = "Chart time range"
    public var weightChart = "Weight chart"
    public var barChart = "Bar chart"
    public var areaChart = "Area chart"
    public var caloriesChart = "Calories chart"
    public var swipeHint = "Swipe up or down to explore dates."
    public var emptyPeriod = "No data for this period"
    public var noData = "No data"
    public var noActivity = "No activity"
    public var less = "Less"
    public var more = "More"
    public var kcalPerDay = "kcal / day"
    public var kcal = "kcal"
    public var kg = "kg"
    public var kilograms = "kilograms"
    public var kilocalories = "kilocalories"
    public var thousands = "k"
    public var missing = "—"
    public var macronutrients = "Macronutrients"
    public var carbs = "Carbs"
    public var protein = "Protein"
    public var fats = "Fats"
    public var fiber = "Fiber"
    public var workoutActivity = "Workout activity"
    public var week = "1W"
    public var twoWeeks = "2W"
    public var month = "1M"
    public var threeMonths = "3M"
    public var openDetails: (String) -> String = { "Open \($0) details" }
    public var lastDays: (Int) -> String = { "Last \($0) days" }
    public var dailyPercent: (String) -> String = { "\($0)% of daily calorie goal" }
    public var goalPercent: (String) -> String = { "\($0)% of goal" }
    public var loggedDays: (Int, Int) -> String = { "\($0) of \($1) days logged" }
    public var goal: (String) -> String = { "Goal: \($0)" }
    public var goalLine: (String) -> String = { "\($0) goal" }
    public var average: (String) -> String = { "Average \($0)" }
    public var day: (Int) -> String = { "Day \($0)" }
    public var activeDays: (Int) -> String = { $0 == 1 ? "1 day" : "\($0) days" }

    public func period(_ period: VividChartPeriod) -> String {
        switch period {
        case .week: return week
        case .twoWeeks: return twoWeeks
        case .month: return month
        case .threeMonths: return threeMonths
        }
    }

    public static func localized(for locale: Locale) -> Self {
        var text = Self()
        guard locale.language.languageCode?.identifier == "it" else { return text }
        text.calories = "Calorie"
        text.strengthProgression = "Progressione della forza"
        text.estimatedMax = "Massimale stimato (1RM)"
        text.strengthLoad = "Carico sollevato"
        text.periodRecord = "Record del periodo"
        text.year = "1A"
        text.weight = "Peso"
        text.dailyGoal = "Obiettivo giornaliero"
        text.today = "Oggi"
        text.remaining = "Rimanenti"
        text.lowest = "Minimo"
        text.highest = "Massimo"
        text.change = "Variazione"
        text.closeDetails = "Chiudi dettagli calorie"
        text.dailyAverage = "MEDIA GIORNALIERA"
        text.loggedAverage = "Media giornaliera · giorni registrati"
        text.weeklyAverage = "Gruppi di 7 giorni · media giornaliera"
        text.bucketInfo = "Gruppi di 7 giorni · kcal medie per giorno registrato"
        text.explore = "Tocca o trascina per esplorare i valori"
        text.totalCalories = "Calorie totali"
        text.goalReached = "Obiettivo raggiunto"
        text.highestIntake = "Apporto massimo"
        text.lowestIntake = "Apporto minimo"
        text.note = "Le medie e gli obiettivi considerano solo i giorni registrati. I dati di oggi potrebbero essere incompleti."
        text.timeRange = "Periodo"
        text.chartTimeRange = "Periodo del grafico"
        text.weightChart = "Grafico del peso"
        text.barChart = "Grafico a barre"
        text.areaChart = "Grafico ad area"
        text.caloriesChart = "Grafico delle calorie"
        text.swipeHint = "Scorri verso l’alto o il basso per esplorare le date."
        text.emptyPeriod = "Nessun dato per questo periodo"
        text.noData = "Nessun dato"
        text.noActivity = "Nessuna attività"
        text.less = "Meno"
        text.more = "Più"
        text.kcalPerDay = "kcal / giorno"
        text.kilograms = "chilogrammi"
        text.kilocalories = "chilocalorie"
        text.macronutrients = "Macronutrienti"
        text.carbs = "Carboidrati"
        text.protein = "Proteine"
        text.fats = "Grassi"
        text.fiber = "Fibre"
        text.workoutActivity = "Attività fisica"
        text.week = "1S"
        text.twoWeeks = "2S"
        text.openDetails = { "Apri dettagli \($0)" }
        text.lastDays = { "Ultimi \($0) giorni" }
        text.dailyPercent = { "\($0)% dell’obiettivo calorico giornaliero" }
        text.goalPercent = { "\($0)% dell’obiettivo" }
        text.loggedDays = { "Giorni registrati: \($0) su \($1)" }
        text.goal = { "Obiettivo: \($0)" }
        text.goalLine = { "Obiettivo \($0)" }
        text.average = { "Media \($0)" }
        text.day = { "Giorno \($0)" }
        text.activeDays = { $0 == 1 ? "1 giorno" : "\($0) giorni" }
        return text
    }
}

#if os(iOS) && canImport(SwiftUI)
import SwiftUI

private enum ChartLabelsKey: EnvironmentKey {
    static let defaultValue: VividChartLabels? = nil
}

extension EnvironmentValues {
    var vividChartLabels: VividChartLabels {
        get { self[ChartLabelsKey.self] ?? .localized(for: locale) }
        set { self[ChartLabelsKey.self] = newValue }
    }
}

public extension View {
    /// Set formatting and reading direction, then write the captions in your own language.
    func vividChartLanguage(_ locale: Locale, labels: VividChartLabels) -> some View {
        environment(\.locale, locale)
            .environment(\.layoutDirection, locale.language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight)
            .vividChartLabels(labels)
    }

    func vividChartLanguage(_ locale: Locale, configure: (inout VividChartLabels) -> Void) -> some View {
        var labels = VividChartLabels.localized(for: locale)
        configure(&labels)
        return vividChartLanguage(locale, labels: labels)
    }

    func vividChartLabels(_ labels: VividChartLabels) -> some View {
        environment(\.vividChartLabels, labels)
    }
}
#endif
