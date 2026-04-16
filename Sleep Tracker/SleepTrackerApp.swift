import SwiftUI

@main
struct SleepTrackerApp: App {
    @StateObject private var store = SleepStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
