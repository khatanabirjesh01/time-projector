import SwiftUI

@main
struct TimeProjectorApp: App {
    @StateObject private var store = GoalStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
        .defaultSize(width: 1_160, height: 760)

        MenuBarExtra("Time Projector", systemImage: "circle.dotted.circle") {
            MenuBarView()
                .environmentObject(store)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environmentObject(store)
        }
    }
}
