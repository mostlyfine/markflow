import SwiftUI

@main
struct MarkdwnViewerApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 700, minHeight: 500)
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("開く...") {
                    appState.openFile()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
        }
    }
}
