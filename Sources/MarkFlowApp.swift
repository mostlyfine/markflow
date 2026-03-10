import SwiftUI

@main
struct MarkFlowApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 700, minHeight: 500)
                .onAppear {
                    appDelegate.appState = appState
                }
                .sheet(isPresented: $appState.showSettings) {
                    CSSSettingsView(isPresented: $appState.showSettings)
                        .environmentObject(appState)
                }
        }
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("設定...") {
                    appState.showSettings = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }
            CommandGroup(replacing: .newItem) {
                Button("開く...") {
                    appState.openFile()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            CommandGroup(after: .newItem) {
                Button("再読み込み") {
                    appState.reload()
                }
                .keyboardShortcut("r", modifiers: .control)
                .disabled(appState.fileURL == nil)
            }
        }
    }
}
