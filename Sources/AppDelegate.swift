import AppKit

extension Notification.Name {
    static let openMarkdownFile = Notification.Name("MarkFlow.openMarkdownFile")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    /// コールドスタート時にファイルURLを保持。ContentView の .task で消費される。
    static var initialFileURL: URL?
    private var pendingURLs: [URL] = []
    private var didFinishLaunching = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Apple Event を直接処理し、SwiftUI が追加ウィンドウを生成するのを防ぐ
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleOpenDocuments(_:withReply:)),
            forEventClass: AEEventClass(kCoreEventClass),
            andEventID: AEEventID(kAEOpenDocuments)
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidBecomeKey(_:)),
            name: NSWindow.didBecomeKeyNotification,
            object: nil
        )
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        didFinishLaunching = true
        for window in NSApp.windows {
            window.isRestorable = false
        }
    }

    @objc private func handleOpenDocuments(_ event: NSAppleEventDescriptor, withReply reply: NSAppleEventDescriptor) {
        guard let directObject = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject)) else { return }
        var urls: [URL] = []
        let count = max(directObject.numberOfItems, 1)
        for i in 1...count {
            let desc = directObject.numberOfItems > 0 ? directObject.atIndex(i) : directObject
            if let desc = desc, let url = urlFromDescriptor(desc) {
                urls.append(url)
            }
        }
        let valid = urls.filter { AppState.markdownExtensions.contains($0.pathExtension.lowercased()) }
        guard !valid.isEmpty else { return }

        if didFinishLaunching {
            // ウォームスタート: 通知で既存ウィンドウに送る
            pendingURLs.append(contentsOf: valid)
            dispatchPendingURLs()
        } else {
            // コールドスタート: 最初のURLはContentViewの.taskで消費、残りはpendingに
            AppDelegate.initialFileURL = valid.first
            pendingURLs.append(contentsOf: valid.dropFirst())
        }
    }

    private nonisolated func urlFromDescriptor(_ desc: NSAppleEventDescriptor) -> URL? {
        if let coerced = desc.coerce(toDescriptorType: typeFileURL),
           let urlString = String(data: coerced.data, encoding: .utf8) {
            return URL(string: urlString)
        }
        if let str = desc.stringValue {
            return str.hasPrefix("file://") ? URL(string: str) : URL(fileURLWithPath: str)
        }
        return nil
    }

    @objc private func windowDidBecomeKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        window.tabbingMode = .preferred
        window.isRestorable = false
        dispatchPendingURLs()
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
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
