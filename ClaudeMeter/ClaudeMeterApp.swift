import SwiftUI

@main
struct ClaudeMeterApp: App {

    @StateObject private var appState = AppState.shared

    var body: some Scene {
        MenuBarExtra {
            DropdownView()
                .environmentObject(appState)
        } label: {
            MenuBarLabel()
                .environmentObject(appState)
        }
        .menuBarExtraStyle(.window)

        // Full window for API cost breakdown & analysis. Opened from the
        // dropdown's "Open Dashboard…" via openWindow(id: "cost-dashboard").
        Window("API Cost Dashboard", id: "cost-dashboard") {
            DashboardView()
        }
        .windowResizability(.contentMinSize)
    }
}
