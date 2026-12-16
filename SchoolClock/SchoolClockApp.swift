import SwiftUI

@main
struct SchoolClockApp: App {
    @StateObject private var store = ScheduleStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(store.theme.colorScheme)
                .tint(store.accent.color)
        }
    }
}
