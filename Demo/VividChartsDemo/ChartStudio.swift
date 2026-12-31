import SwiftUI
import VividCharts

private enum ChartKind {
    case bars, area, donut, heatmap
}

private struct Settings {
    var style = VividChartStyle()
    var colors: [WritableKeyPath<VividChartTheme, Color>: Color] = [:]
    var radius: CGFloat = 24
    var title = ""
    var unit = "€"
    var spokenUnit = ""
    var decimals = 0
    var currency = false
    var axisUnit = false
    var dates = false
    var numericDates = false
    var customRange = false
    var minimum = -50.0
    var maximum = 150.0
    var showGoal = true
    var goal = 80.0
    var goalText = ""
    var names = ["Web", "App", "Store", "Ads", "Email"]
    var amounts = [52.0, 96, 68, -24, 112]
    var empty = false
    var center = "100"
    var caption = "%"
    var shares = [40.0, 30, 25, 5]
    var slices: [Color] = [.indigo, .teal, .orange, .pink]
    var levels: [Color] = [.gray.opacity(0.16), .cyan, .blue, .indigo]
    var customPalette = false
    var rows = 5
    var cell = 0
    var cells = DemoData.workouts.map { $0 * 40 }
    var cellLabels = Array(repeating: "", count: DemoData.workouts.count)
    var templates: [String: String] = [:]
    var less = ""
    var more = ""
    var noData = ""
    var exercise = ""
    var calorieGoal = DemoData.goal
    var showPeriods = true
    var period = VividChartPeriod.week
    var labels: [WritableKeyPath<VividChartLabels, String>: String] = [:]
}

struct ChartStudio: View {
    let italian: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.locale) private var locale
    @State private var kind = ChartKind.bars
    @State private var settings = Settings()
    @State private var showDetails = false
    @State private var replay = 0

    private func t(_ it: String, _ en: String) -> String { italian ? it : en }
    private var theme: VividChartTheme {
        var result = VividChartTheme.standard(for: scheme)
        for (key, color) in settings.colors { result[keyPath: key] = color }
        result.cornerRadius = settings.radius
        return result
    }
    private var labels: VividChartLabels {
        var result = VividChartLabels.localized(for: locale)
        for (key, text) in settings.labels where !text.isEmpty { result[keyPath: key] = text }
        if !settings.less.isEmpty { result.less = settings.less }
        if !settings.more.isEmpty { result.more = settings.more }
        if !settings.noData.isEmpty {
            result.noData = settings.noData
            result.emptyPeriod = settings.noData
        }
        let templates = settings.templates
        func render(_ text: String, _ value: String) -> String {
            text.replacingOccurrences(of: "{1}", with: value)
        }
        if let text = templates["openDetails"] { result.openDetails = { render(text, $0) } }
        if let text = templates["lastDays"] { result.lastDays = { render(text, String($0)) } }
        if let text = templates["dailyPercent"] { result.dailyPercent = { render(text, $0) } }
        if let text = templates["goalPercent"] { result.goalPercent = { render(text, $0) } }
        if let text = templates["loggedDays"] {
            result.loggedDays = { render(text, String($0)).replacingOccurrences(of: "{2}", with: String($1)) }
        }
        if let text = templates["goal"] { result.goal = { render(text, $0) } }
        if let text = templates["goalLine"] { result.goalLine = { render(text, $0) } }
        if let text = templates["average"] { result.average = { render(text, $0) } }
        if let text = templates["day"] { result.day = { render(text, String($0)) } }
        if let text = templates["activeDays"] { result.activeDays = { render(text, String($0)) } }
        return result
    }
    private var palette: [Color] { settings.customPalette ? settings.levels : theme.activityColors(for: scheme) }
    private var metric: VividMetric {
        let s = settings
        var result = VividMetric(s.title.isEmpty ? t("Ricavi", "Revenue") : s.title,
                                unit: s.unit, spokenUnit: s.spokenUnit.isEmpty ? nil : s.spokenUnit,
                                decimals: s.decimals)
        if s.customRange { result.domain = s.minimum...s.maximum }
        if s.currency {
            result.valueLabel = { value, locale in
                value.formatted(.currency(code: "EUR").locale(locale).precision(.fractionLength(s.decimals)))
            }
        }
        if s.axisUnit {
            result.axisLabel = { value, locale in value.formatted(.number.locale(locale)) + (s.currency ? " €" : s.unit) }
        }
        if s.numericDates {
            result.xLabel = { point, locale in
                point.date.formatted(.dateTime.day().month(.twoDigits).locale(locale))
            }
        }
        if !s.goalText.isEmpty {
            result.goalLabel = { value, locale in s.goalText + " " + value.formatted(.number.locale(locale)) }
        }
        return result
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                Picker(t("Grafico", "Chart"), selection: $kind) {
                    Text(t("Barre", "Bars")).tag(ChartKind.bars)
                    Text(t("Area", "Area")).tag(ChartKind.area)
                    Text(t("Anello", "Donut")).tag(ChartKind.donut)
                    Text(t("Mappa", "Map")).tag(ChartKind.heatmap)
                }
                .pickerStyle(.segmented).padding(.horizontal, 16).padding(.vertical, 8)
                let pinned = proxy.size.height >= 520
                if pinned { preview }
                Form {
                    if !pinned { Section { preview } }
                    chartControls
                    if kind != .donut { metricControls }
                    themeControls
                    Section {
                        NavigationLink {
                            fitness
                        } label: {
                            Label(t("Card e dettagli fitness", "Fitness cards and details"), systemImage: "figure.run")
                        }
                    } footer: {
                        Text(t("Le card usano lo stesso tema e stile.", "Cards share the current theme and style."))
                    }
                }
                .id(kind)
                .scrollDismissesKeyboard(.interactively)
            }
            .background(Color(uiColor: .systemGroupedBackground))
        }
        .vividChartLabels(labels)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    settings = Settings()
                    replay += 1
                } label: { Image(systemName: "arrow.counterclockwise") }
                .accessibilityLabel(t("Ripristina tutto", "Reset all"))
            }
        }
    }

    private var preview: some View {
        VStack(spacing: 8) {
            HStack {
                Text(kind == .donut ? t("Canali", "Channels") : metric.title)
                    .font(.headline).lineLimit(1)
                Spacer()
                if kind == .bars || kind == .area {
                    Button { replay += 1 } label: { Image(systemName: "play.circle") }
                        .accessibilityLabel(t("Ripeti animazione", "Replay animation"))
                }
            }
            plot.id(replay).frame(maxWidth: .infinity).frame(height: kind == .donut ? 210 : 174)
        }
        .padding(14)
        .background(theme.card, in: RoundedRectangle(cornerRadius: theme.cornerRadius))
        .padding(.horizontal, 16)
    }

    @ViewBuilder private var plot: some View {
        let s = settings
        let goal = s.showGoal ? s.goal : nil
        let categories = s.names.indices.map { VividCategory(s.names[$0], value: s.empty ? nil : s.amounts[$0]) }
        let points = zip(DemoData.dates.suffix(s.amounts.count), s.amounts).map {
            VividChartPoint(date: $0, value: s.empty ? nil : $1)
        }
        switch kind {
        case .bars:
            if s.dates {
                VividRoundedBarChart(points: points, goal: goal, theme: theme, style: s.style, metric: metric)
            } else {
                VividRoundedBarChart(categories: categories, metric: metric, goal: goal, theme: theme, style: s.style)
            }
        case .area:
            if s.dates {
                VividSmoothAreaChart(points: points, theme: theme, style: s.style, metric: metric)
            } else {
                VividSmoothAreaChart(categories: categories, metric: metric, theme: theme, style: s.style)
            }
        case .donut:
            let segments = s.shares.indices.map {
                VividDonutSegment(s.names[$0], value: s.empty ? 0 : s.shares[$0], color: s.slices[$0])
            }
            VividDonutChart(segments: segments, centerText: s.center, unit: s.caption, theme: theme, style: s.style)
        case .heatmap:
            let names = s.cellLabels.indices.map { i in
                s.cellLabels[i].isEmpty ? metric.title + " " + String(i + 1) : s.cellLabels[i]
            }
            VividHeatmapChart(values: s.empty ? [] : s.cells, rows: s.rows,
                              colors: palette, labels: names, theme: theme, style: s.style, metric: metric)
        }
    }

    private func slider<V: BinaryFloatingPoint>(_ title: String, _ value: Binding<V>,
                                                _ range: ClosedRange<V>, step: V = 1) -> some View
    where V.Stride == V {
        VStack {
            LabeledContent(title, value: Double(value.wrappedValue).formatted(.number.precision(.fractionLength(0...2))))
            Slider(value: value, in: range, step: step).accessibilityLabel(title)
        }
    }

    @ViewBuilder private var chartControls: some View {
        Section("VividChartStyle") {
            switch kind {
            case .bars:
                slider(t("Larghezza", "Width"), $settings.style.barWidthRatio, 0.1...1, step: 0.05)
                slider(t("Raggio", "Corner radius"), $settings.style.barCornerRadius, 0...24)
                Toggle(t("Sfondo delle barre", "Bar tracks"), isOn: $settings.style.showBarTracks)
                Toggle(t("Obiettivo", "Goal"), isOn: $settings.showGoal)
                if settings.showGoal {
                    slider(t("Valore", "Value"), $settings.goal, -100...200)
                    TextField(t("Etichetta obiettivo", "Goal label"), text: $settings.goalText)
                }
            case .area:
                slider(t("Spessore", "Line width"), $settings.style.lineWidth, 0.5...12, step: 0.5)
                Toggle(t("Curva morbida", "Smooth curve"), isOn: $settings.style.smoothLine)
                Toggle(t("Riempimento", "Area fill"), isOn: $settings.style.showAreaFill)
            case .donut:
                slider(t("Spessore", "Ring width"), $settings.style.ringWidthRatio, 0.02...0.30, step: 0.01)
                slider(t("Diametro massimo", "Maximum diameter"), $settings.style.ringMaxDiameter, 80...220)
                TextField(t("Testo centrale", "Center text"), text: $settings.center)
                TextField(t("Unità centrale", "Center unit"), text: $settings.caption)
            case .heatmap:
                Stepper(t("Righe", "Rows") + " · \(settings.rows)", value: $settings.rows, in: 1...10)
                slider(t("Spaziatura", "Spacing"), $settings.style.cellSpacingRatio, 0...0.8, step: 0.02)
                slider(t("Raggio celle", "Cell radius"), $settings.style.cellCornerRatio, 0...0.5, step: 0.02)
                TextField(labels.less, text: $settings.less)
                TextField(labels.more, text: $settings.more)
            }
            if kind == .donut || kind == .heatmap {
                Toggle(t("Legenda", "Legend"), isOn: $settings.style.showLegend)
            } else {
                Toggle(t("Griglia", "Grid"), isOn: $settings.style.showGrid)
                Toggle("Tooltip", isOn: $settings.style.showTooltip)
                Toggle(t("Feedback aptico", "Haptics"), isOn: $settings.style.haptics)
                Toggle(t("Animazioni", "Animations"), isOn: $settings.style.animated)
            }
        }
        Section(t("Dati", "Data")) {
            Toggle(t("Simula dati assenti", "Show empty state"), isOn: $settings.empty)
            if settings.empty { TextField(t("Messaggio", "Empty message"), text: $settings.noData) }
            if kind == .heatmap {
                DisclosureGroup(t("Modifica celle", "Edit cells")) {
                    Stepper(t("Cella", "Cell") + " · \(settings.cell + 1)", value: $settings.cell,
                            in: 0...(settings.cells.count - 1))
                    slider(t("Valore", "Value"), $settings.cells[settings.cell], -100...200)
                    TextField(t("Etichetta VoiceOver", "VoiceOver label"), text: $settings.cellLabels[settings.cell])
                }
                Toggle(t("Palette personalizzata", "Custom palette"), isOn: $settings.customPalette)
                if settings.customPalette {
                    ForEach(settings.levels.indices, id: \.self) { i in
                        ColorPicker(t("Livello", "Level") + " \(i + 1)", selection: $settings.levels[i])
                    }
                }
            } else {
                if kind != .donut {
                    Toggle(t("Serie temporale", "Time series"), isOn: $settings.dates)
                    if settings.dates { Toggle(t("Date numeriche", "Numeric dates"), isOn: $settings.numericDates) }
                }
                DisclosureGroup(t("Modifica valori", "Edit values")) {
                    ForEach(0..<(kind == .donut ? 4 : 5), id: \.self) { i in
                        VStack {
                            if kind == .donut || !settings.dates {
                                TextField(t("Categoria", "Category"), text: $settings.names[i])
                            }
                            if kind == .donut {
                                ColorPicker(t("Colore", "Color"), selection: $settings.slices[i])
                                slider(t("Quota", "Share"), $settings.shares[i], 0...100)
                            } else {
                                slider("#\(i + 1)", $settings.amounts[i], -100...200)
                            }
                        }
                    }
                }
            }
        }
    }

    private var metricControls: some View {
        Section("VividMetric") {
            TextField(t("Titolo", "Title"), text: $settings.title)
            Toggle(t("Valuta EUR", "EUR currency"), isOn: $settings.currency)
            if !settings.currency {
                TextField(t("Unità", "Unit"), text: $settings.unit)
                TextField(t("Unità VoiceOver", "VoiceOver unit"), text: $settings.spokenUnit)
            }
            Stepper(t("Decimali", "Decimals") + " · \(settings.decimals)", value: $settings.decimals, in: 0...6)
            if kind != .heatmap {
                Toggle(t("Unità sull’asse", "Axis units"), isOn: $settings.axisUnit)
            }
            Toggle(t("Intervallo personalizzato", "Custom range"), isOn: $settings.customRange)
            if settings.customRange {
                slider("Min", $settings.minimum, -200...0)
                slider("Max", $settings.maximum, 1...400)
            }
        }
    }

    private func color(_ name: String, _ key: WritableKeyPath<VividChartTheme, Color>) -> some View {
        ColorPicker(name, selection: Binding(get: { theme[keyPath: key] }, set: { settings.colors[key] = $0 }))
    }

    private var themeControls: some View {
        Section("VividChartTheme") {
            color(t("Accento", "Accent"), \.accent)
            color(t("Evidenziazione", "Highlight"), \.highlight)
            color(t("Fine sfumatura", "Gradient end"), \.gradientEnd)
            color(t("Sfondo", "Card"), \.card)
            slider(t("Raggio card", "Card radius"), $settings.radius, 0...40)
            DisclosureGroup(t("Altri colori", "More colors")) {
                color(t("Griglia", "Grid"), \.grid)
                color(t("Testo secondario", "Secondary text"), \.secondaryText)
                color(t("Traccia", "Track"), \.track)
                color(t("Obiettivo", "Goal"), \.goal)
                color(t("Sfondo tooltip", "Tooltip background"), \.tooltipBackground)
                color(t("Dettaglio calorie", "Calorie sheet"), \.sheet)
                color(t("Riquadri dettaglio", "Detail tiles"), \.tile)
            }
        }
    }

    private var fitness: some View {
        Form {
            Section {
                TextField(t("Nome esercizio", "Exercise name"), text: $settings.exercise)
                Toggle(t("Selettori periodo", "Period selectors"), isOn: $settings.showPeriods)
                VividChartPeriodSelector(selection: $settings.period)
                slider(labels.dailyGoal, $settings.calorieGoal, 1000...4500, step: 50)
                DisclosureGroup(t("Etichette", "Labels")) {
                    ForEach(Self.captions.indices, id: \.self) { index in
                        let key = Self.captions[index]
                        let original = VividChartLabels.localized(for: locale)[keyPath: key]
                        TextField(original, text: Binding(get: { settings.labels[key] ?? "" },
                                                         set: { settings.labels[key] = $0 }))
                    }
                }
                DisclosureGroup(t("Testi dinamici", "Dynamic labels")) {
                    Text(t("Usa {1} per il valore e {2} per il totale dei giorni.",
                           "Use {1} for the value and {2} for total days."))
                        .font(.footnote).foregroundStyle(.secondary)
                    ForEach(["openDetails", "lastDays", "dailyPercent", "goalPercent", "loggedDays",
                             "goal", "goalLine", "average", "day", "activeDays"], id: \.self) { name in
                        VStack(alignment: .leading) {
                            Text(name).font(.caption).foregroundStyle(.secondary)
                            TextField(name == "loggedDays" ? "{1} / {2}" : "{1}", text: Binding(
                                get: { settings.templates[name] ?? "" },
                                set: { settings.templates[name] = $0.isEmpty ? nil : $0 }))
                        }
                    }
                }
            }
            Section {
                VividStrengthProgressionChart(sets: DemoData.strength,
                    exercise: settings.exercise.isEmpty ? nil : settings.exercise,
                    referenceDate: DemoData.referenceDate, calendar: DemoData.calendar,
                    theme: theme, style: settings.style)
                VividMacronutrientsCard(carbs: settings.shares[0], protein: settings.shares[1],
                    fats: settings.shares[2], fiber: settings.shares[3], calories: settings.calorieGoal,
                    theme: theme, carbsColor: settings.slices[0], proteinColor: settings.slices[1],
                    fatsColor: settings.slices[2], fiberColor: settings.slices[3], style: settings.style)
                VividWorkoutActivityCard(values: DemoData.workouts, rows: settings.rows, theme: theme,
                                         colors: palette, style: settings.style)
                VividCaloriesCard(entries: DemoData.calories, goal: settings.calorieGoal, period: settings.period,
                    referenceDate: DemoData.referenceDate, calendar: DemoData.calendar, theme: theme,
                    style: settings.style, showsPeriodSelector: settings.showPeriods) { showDetails = true }
                    .id("calories-" + settings.period.rawValue)
                VividWeightCard(entries: DemoData.weights, period: settings.period, referenceDate: DemoData.referenceDate,
                    calendar: DemoData.calendar, theme: theme, style: settings.style,
                    showsPeriodSelector: settings.showPeriods)
                    .id("weight-" + settings.period.rawValue)
            }
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Fitness")
        .sheet(isPresented: $showDetails) {
            VividCaloriesDetailView(entries: DemoData.calories, goal: settings.calorieGoal, period: settings.period,
                referenceDate: DemoData.referenceDate, calendar: DemoData.calendar, theme: theme, style: settings.style)
                .presentationDragIndicator(.visible)
        }
        .vividChartLabels(labels)
    }

    private static let captions: [WritableKeyPath<VividChartLabels, String>] = [
        \.strengthProgression, \.estimatedMax, \.strengthLoad, \.periodRecord, \.sixMonths, \.year,
        \.macronutrients, \.carbs, \.protein, \.fats, \.fiber, \.workoutActivity, \.noActivity,
        \.calories, \.weight, \.dailyGoal, \.today, \.remaining, \.lowest, \.highest, \.change,
        \.closeDetails, \.dailyAverage, \.loggedAverage, \.weeklyAverage, \.bucketInfo, \.explore,
        \.totalCalories, \.goalReached, \.highestIntake, \.lowestIntake, \.note, \.timeRange,
        \.chartTimeRange, \.weightChart, \.caloriesChart, \.swipeHint, \.kcalPerDay, \.kcal, \.kg,
        \.kilograms, \.kilocalories, \.missing, \.week, \.twoWeeks, \.month, \.threeMonths
    ]
}

#Preview("Chart studio") { DemoView() }
