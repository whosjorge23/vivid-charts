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
    @State private var appearance: ColorScheme? = nil
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            ChartStudio(italian: italian)
            .navigationTitle("VividCharts")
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
        }
        .tint(VividChartTheme.standard(for: scheme).accent)
        .vividChartLanguage(locale, labels: .localized(for: locale))
        .preferredColorScheme(appearance)
    }
}

#Preview("Studio · Dark") { DemoView().preferredColorScheme(.dark) }
#Preview("Studio · Light") { DemoView().preferredColorScheme(.light) }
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
