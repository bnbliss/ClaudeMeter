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
                .environmentObject(appState.pollingManager)
        }
        .menuBarExtraStyle(.window)
    }
}
