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

        Window("Usage Analytics", id: DashboardWindow.id) {
            DashboardView()
        }
        .defaultSize(width: 620, height: 720)
        .windowResizability(.contentSize)

        Window("TokenMeter Settings", id: SettingsWindow.id) {
            SettingsView()
                .environmentObject(appState)
        }
        .defaultSize(width: 440, height: 500)
        .windowResizability(.contentSize)
    }
}

/// Identifiers for the app's auxiliary windows.
enum DashboardWindow {
    static let id = "dashboard"
}

enum SettingsWindow {
    static let id = "settings"
}
