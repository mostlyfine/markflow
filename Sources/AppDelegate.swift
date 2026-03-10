import AppKit

extension Notification.Name {
    static let openMarkdownFile = Notification.Name("MarkFlow.openMarkdownFile")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var pendingURLs: [URL] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidBecomeKey(_:)),
            name: NSWindow.didBecomeKeyNotification,
            object: nil
        )
        for arg in CommandLine.arguments.dropFirst() where !arg.hasPrefix("-") {
            let url = URL(fileURLWithPath: arg)
            if FileManager.default.fileExists(atPath: url.path),
               AppState.markdownExtensions.contains(url.pathExtension.lowercased()) {
                pendingURLs.append(url)
                break
            }
        }
    }

    @objc private func windowDidBecomeKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        window.tabbingMode = .preferred
        dispatchPendingURLs()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        let valid = urls.filter { AppState.markdownExtensions.contains($0.pathExtension.lowercased()) }
        pendingURLs.append(contentsOf: valid)
        dispatchPendingURLs()
    }

    private func dispatchPendingURLs() {
        guard !pendingURLs.isEmpty, NSApp.keyWindow != nil else { return }
        postOpenFile(pendingURLs.removeFirst())
        for url in pendingURLs {
            NSApp.sendAction(#selector(NSApplication.newWindowForTab(_:)), to: nil, from: nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.postOpenFile(url)
            }
        }
        pendingURLs.removeAll()
    }

    private func postOpenFile(_ url: URL) {
        NotificationCenter.default.post(name: .openMarkdownFile, object: nil, userInfo: ["url": url])
    }
}
