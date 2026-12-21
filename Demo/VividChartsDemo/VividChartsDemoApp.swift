import SwiftUI
import VividCharts

@main
struct VividChartsDemoApp: App {
    var body: some Scene { WindowGroup { DemoView() } }
}

struct DemoView: View {
    @State private var language = UserDefaults.standard.string(forKey: "DemoLanguage") ?? "system"
    private var locale: Locale { language == "system" ? .current : Locale(identifier: language) }
    private var italian: Bool { locale.language.languageCode?.identifier == "it" }
    @State private var showCalories = false
    @State private var appearance: ColorScheme? = nil
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(italian ? "I TUOI PROGRESSI" : "YOUR PROGRESS").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    VividStrengthProgressionChart(sets: DemoData.strength,
                        exercise: italian ? "Curl con manubri" : "Dumbbell biceps curl",
                        referenceDate: DemoData.referenceDate, calendar: DemoData.calendar)
                    DistributionDemo()
                    VividCaloriesCard(entries: DemoData.calories, goal: DemoData.goal,
                                    referenceDate: DemoData.referenceDate, calendar: DemoData.calendar) {
                        showCalories = true
                    }
                    VividWeightCard(entries: DemoData.weights, referenceDate: DemoData.referenceDate,
                                  calendar: DemoData.calendar, showsPeriodSelector: true)
                    Button { showCalories = true } label: {
                        Label(italian ? "Esplora lo storico delle calorie" : "Explore calorie history", systemImage: "chart.bar.xaxis")
                            .font(.headline).frame(maxWidth: .infinity).padding(12)
                    }.buttonStyle(.borderedProminent)
                    Text(italian ? "Dati demo · 20 dic 2026" : "Demo data · Dec 20, 2026").font(.caption2).foregroundStyle(.secondary)
                }.padding(16)
            }
            .background((scheme == .dark ? Color.black : Color(uiColor: .systemGroupedBackground)).ignoresSafeArea())
            .navigationTitle(italian ? "Andamento" : "Trends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker(italian ? "Lingua" : "Language", selection: $language) {
                            Text(italian ? "Sistema" : "System").tag("system")
                            Text("English").tag("en")
                            Text("Italiano").tag("it")
                        }
                    } label: { Image(systemName: "globe") }
                    .accessibilityLabel(italian ? "Lingua" : "Language")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button(italian ? "Sistema" : "System", systemImage: "iphone") { appearance = nil }
                        Button(italian ? "Chiaro" : "Light", systemImage: "sun.max") { appearance = .light }
                        Button(italian ? "Scuro" : "Dark", systemImage: "moon") { appearance = .dark }
                    } label: { Image(systemName: "circle.lefthalf.filled") }
                    .accessibilityLabel(italian ? "Aspetto" : "Appearance")
                }
            }
            .sheet(isPresented: $showCalories) {
                VividCaloriesDetailView(entries: DemoData.calories, goal: DemoData.goal,
                                      referenceDate: DemoData.referenceDate, calendar: DemoData.calendar)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
        .tint(VividChartTheme.standard(for: scheme).accent)
        .vividChartLanguage(locale, labels: .localized(for: locale))
        .preferredColorScheme(appearance)
    }
}

#Preview("Trends · Dark") { DemoView().preferredColorScheme(.dark) }
#Preview("Trends · Light") { DemoView().preferredColorScheme(.light) }
#Preview("Calories sheet") {
    VividCaloriesDetailView(entries: DemoData.calories, goal: DemoData.goal,
                          referenceDate: DemoData.referenceDate, calendar: DemoData.calendar)
        .preferredColorScheme(.dark)
}
#Preview("Weight card") {
    VividWeightCard(entries: DemoData.weights, referenceDate: DemoData.referenceDate,
                  calendar: DemoData.calendar, showsPeriodSelector: true)
        .padding().preferredColorScheme(.dark)
}

private struct DistributionDemo: View {
    // Five rows per column, with 24 active days across the 70-day window.
    private let workouts: [Double] = [
        0, 0, 3, 2, 0,   1, 0, 0, 0, 3,   2, 1, 0, 0, 0,   3, 0, 1, 0, 0,
        0, 3, 0, 0, 0,   0, 0, 3, 2, 0,   1, 0, 0, 0, 2,   2, 0, 0, 0, 3,
        3, 2, 0, 0, 0,   0, 0, 2, 0, 0,   0, 0, 3, 1, 0,   0, 0, 0, 3, 0,
        2, 0, 0, 0, 3,   0, 3, 0, 0, 0
    ]

    var body: some View {
        VividMacronutrientsCard(carbs: 40, protein: 30, fats: 25, fiber: 5, calories: 2850)
        VividWorkoutActivityCard(values: workouts)
    }
}
