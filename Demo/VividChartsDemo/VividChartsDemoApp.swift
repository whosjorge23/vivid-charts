import SwiftUI
import VividCharts

@main
struct VividChartsDemoApp: App {
    var body: some Scene { WindowGroup { DemoView() } }
}

struct DemoView: View {
    @State private var showCalories = false
    @State private var appearance: ColorScheme? = nil
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("YOUR PROGRESS").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    VividCaloriesCard(entries: DemoData.calories, goal: DemoData.goal,
                                    referenceDate: DemoData.referenceDate, calendar: DemoData.calendar) {
                        showCalories = true
                    }
                    VividWeightCard(entries: DemoData.weights, referenceDate: DemoData.referenceDate,
                                  calendar: DemoData.calendar, showsPeriodSelector: true)
                    Button { showCalories = true } label: {
                        Label("Explore calorie history", systemImage: "chart.bar.xaxis")
                            .font(.headline).frame(maxWidth: .infinity).padding(12)
                    }.buttonStyle(.borderedProminent)
                    Text("Demo data · Dec 20, 2026").font(.caption2).foregroundStyle(.secondary)
                }.padding(16)
            }
            .background((scheme == .dark ? Color.black : Color(uiColor: .systemGroupedBackground)).ignoresSafeArea())
            .navigationTitle("Trends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("System", systemImage: "iphone") { appearance = nil }
                        Button("Light", systemImage: "sun.max") { appearance = .light }
                        Button("Dark", systemImage: "moon") { appearance = .dark }
                    } label: { Image(systemName: "circle.lefthalf.filled") }
                    .accessibilityLabel("Appearance")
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
