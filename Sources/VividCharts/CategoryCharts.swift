import Foundation

/// A discrete observation. Charts preserve input order, including repeated labels.
public struct VividCategory: Equatable, Sendable {
    public let label: String
    public let value: Double?

    public init(_ label: String, value: Double?) {
        self.label = label
        self.value = value
    }
}

// Reuse the equally spaced plot and selection logic with ordinal keys.
struct CategorySeries {
    let points: [VividChartPoint]
    let metric: VividMetric

    init(_ categories: [VividCategory], metric: VividMetric) {
        points = categories.enumerated().map { index, category in
            VividChartPoint(date: Date(timeIntervalSinceReferenceDate: Double(index)), value: category.value)
        }
        var presentation = metric
        presentation.xLabel = { point, _ in
            categories[Int(point.date.timeIntervalSinceReferenceDate)].label
        }
        self.metric = presentation
    }
}

#if os(iOS) && canImport(SwiftUI)
import SwiftUI

extension CategorySeries {
    func selection(_ index: Binding<Int?>?) -> Binding<Date?>? {
        guard let index else { return nil }
        return Binding(get: {
            guard let i = index.wrappedValue, points.indices.contains(i) else { return nil }
            return points[i].date
        }, set: { date in
            index.wrappedValue = date.map { Int($0.timeIntervalSinceReferenceDate) }
        })
    }
}

extension VividRoundedBarChart {
    /// Selection is the zero-based index. Category names replace date labels.
    public init(categories: [VividCategory], metric: VividMetric, goal: Double? = nil,
                selection: Binding<Int?>? = nil, theme: VividChartTheme? = nil, style: VividChartStyle = .init()) {
        let series = CategorySeries(categories, metric: metric)
        self.init(points: series.points, goal: goal, selection: series.selection(selection),
                  theme: theme, style: style, metric: series.metric)
    }
}

extension VividSmoothAreaChart {
    public init(categories: [VividCategory], metric: VividMetric, selection: Binding<Int?>? = nil,
                theme: VividChartTheme? = nil, style: VividChartStyle = .init()) {
        let series = CategorySeries(categories, metric: metric)
        self.init(points: series.points, selection: series.selection(selection),
                  theme: theme, style: style, metric: series.metric)
    }
}
#endif
