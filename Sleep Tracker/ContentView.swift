import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            LogSleepView()
                .tabItem {
                    Label("Запись", systemImage: "moon.zzz.fill")
                }

            HistoryView()
                .tabItem {
                    Label("История", systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                }

            AnalyticsView()
                .tabItem {
                    Label("Аналитика", systemImage: "chart.xyaxis.line")
                }
        }
        .tint(SleepTheme.primary)
    }
}
