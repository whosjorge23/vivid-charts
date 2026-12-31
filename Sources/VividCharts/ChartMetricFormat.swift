import Foundation

/// Presentation of a series. Custom formatters receive the view's locale.
public struct VividMetric {
    /// Optional fixed range. Outlying data expands it to avoid clipping.
    public var domain: ClosedRange<Double>?
    public var title: String
    public var unit: String
    public var spokenUnit: String?
    public var decimals: Int?
    public var valueLabel: ((Double, Locale) -> String)?
    public var axisLabel: ((Double, Locale) -> String)?
    public var xLabel: ((VividChartPoint, Locale) -> String)?
    public var goalLabel: ((Double, Locale) -> String)?

    public init(_ title: String, unit: String = "", spokenUnit: String? = nil, decimals: Int? = nil) {
        self.title = title
        self.unit = unit
        self.spokenUnit = spokenUnit
        self.decimals = decimals
    }

    func value(_ number: Double, locale: Locale, spoken: Bool = false) -> String {
        if let valueLabel { return valueLabel(number, locale) }
        let precision = decimals.map { min(15, max(0, $0)) }
        let text = precision.map { number.formatted(.number.locale(locale).precision(.fractionLength($0))) }
            ?? number.formatted(.number.locale(locale))
        let suffix = spoken ? spokenUnit ?? unit : unit
        return suffix.isEmpty ? text : text + " " + suffix
    }

    func axis(_ points: [VividChartPoint], includeZero: Bool = false, goal: Double? = nil) -> VividChartAxis {
        guard let domain, domain.lowerBound.isFinite, domain.upperBound.isFinite,
              domain.lowerBound < domain.upperBound else {
            return .automatic(points, includeZero: includeZero, goal: goal)
        }
        var low = domain.lowerBound
        var high = domain.upperBound
        if includeZero { low = min(low, 0); high = max(high, 0) }
        if let goal, goal.isFinite { low = min(low, goal); high = max(high, goal) }
        for point in points {
            if let value = point.value { low = min(low, value); high = max(high, value) }
        }
        let step = (high - low) / 4
        guard step.isFinite, step > 0 else { return .automatic(points, includeZero: includeZero, goal: goal) }
        return VividChartAxis(lower: low, upper: high, step: step)
    }

    func tick(_ value: Double, step: Double, locale: Locale) -> String {
        if let axisLabel { return axisLabel(value, locale) }
        if abs(value) >= 1e6 || (value != 0 && abs(value) < 1e-4) {
            return value.formatted(.number.locale(locale).notation(.scientific))
        }
        let digits = min(15, max(0, 3 - Int(floor(log10(step)))))
        return value.formatted(.number.locale(locale).precision(.fractionLength(0...digits)))
    }
}

extension VividChartAxis {
    /// Fits signed measurements, optionally including the zero baseline for bars.
    public static func automatic(_ points: [VividChartPoint], includeZero: Bool = false,
                                 goal: Double? = nil) -> Self {
        var values = points.compactMap(\.value)
        if let goal, goal.isFinite { values.append(goal) }
        if includeZero { values.append(0) }
        guard let low = values.min(), let high = values.max(), low != 0 || high != 0 else {
            return Self(lower: 0, upper: 1, step: 0.25)
        }
        let magnitude = max(abs(low), abs(high))
        let span = max(high - low, magnitude * (low == high ? 0.2 : 1e-12))
        let step = niceStep(span / 4)
        let lower = floor((low == high ? low - span / 2 : low) / step) * step
        let upper = ceil((low == high ? high + span / 2 : high) / step) * step
        guard lower.isFinite, upper.isFinite, upper > lower, lower <= low, upper >= high,
              (upper - lower).isFinite, step > 0 else {
            return Self(lower: min(0, low), upper: max(0, high), step: magnitude)
        }
        return Self(lower: lower, upper: upper, step: step)
    }
}

extension VividChartLabels {
    public var caloriesMetric: VividMetric {
        VividMetric(caloriesChart, unit: kcal, spokenUnit: kilocalories, decimals: 0)
    }

    public var weightMetric: VividMetric {
        VividMetric(weightChart, unit: kg, spokenUnit: kilograms, decimals: 1)
    }
}
