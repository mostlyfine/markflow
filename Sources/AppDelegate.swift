import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    var appState: AppState? {
        didSet {
            if let url = pendingURL, let state = appState {
                state.openFile(url: url)
                pendingURL = nil
            }
        }
    }

    private var pendingURL: URL?

    func applicationDidFinishLaunching(_ notification: Notification) {
        for arg in CommandLine.arguments.dropFirst() where !arg.hasPrefix("-") {
            let url = URL(fileURLWithPath: arg)
            if FileManager.default.fileExists(atPath: url.path),
               ["md", "markdown", "mdown"].contains(url.pathExtension.lowercased()) {
                openOrQueue(url)
                break
            }
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first,
              ["md", "markdown", "mdown"].contains(url.pathExtension.lowercased())
        else { return }
        openOrQueue(url)
    }

    private func openOrQueue(_ url: URL) {
        if let state = appState {
            state.openFile(url: url)
        } else {
            pendingURL = url
        }
    }
}
