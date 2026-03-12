import SwiftUI

@main
struct MarkFlowApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @FocusedObject private var focusedAppState: AppState?

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .defaultSize(width: 600, height: 800)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("設定...") { focusedAppState?.showSettings = true }
                    .keyboardShortcut(",", modifiers: .command)
                    .disabled(focusedAppState == nil)
            }
            CommandGroup(replacing: .newItem) {
                Button("開く...") { focusedAppState?.openFile() }
                    .keyboardShortcut("o", modifiers: .command)
                    .disabled(focusedAppState == nil)
                Button("新しいタブ") {
                    NSApp.sendAction(#selector(NSApplication.newWindowForTab(_:)), to: nil, from: nil)
                }
                .keyboardShortcut("t", modifiers: .command)
            }
            CommandGroup(after: .newItem) {
                Button("再読み込み") { focusedAppState?.reload() }
                    .keyboardShortcut("r", modifiers: .command)
                    .disabled(focusedAppState?.fileURL == nil)
            }
        }
    }
}
