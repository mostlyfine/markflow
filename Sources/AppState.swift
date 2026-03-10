import SwiftUI
import AppKit
import UniformTypeIdentifiers

@MainActor
final class AppState: ObservableObject {
    nonisolated static let markdownExtensions = ["md", "markdown", "mdown"]

    @Published var markdownSource: String = ""
    @Published var fileURL: URL?
    @Published var showSettings = false
    @Published var customCSS: String? {
        didSet {
            if let css = customCSS {
                UserDefaults.standard.set(css, forKey: "customCSS")
            } else {
                UserDefaults.standard.removeObject(forKey: "customCSS")
            }
        }
    }

    private var fileWatcher: DispatchSourceFileSystemObject?
    private var reloadWorkItem: DispatchWorkItem?

    var fileName: String { fileURL?.lastPathComponent ?? "" }

    init() {
        customCSS = UserDefaults.standard.string(forKey: "customCSS")
    }

    func openFile(url: URL) {
        loadContent(from: url)
        fileURL = url
        startWatching(url: url)
    }

    func reload() {
        guard let url = fileURL else { return }
        loadContent(from: url)
    }

    private func loadContent(from url: URL) {
        do {
            markdownSource = try String(contentsOf: url, encoding: .utf8)
        } catch {
            let alert = NSAlert()
            alert.messageText = "ファイルを読み込めませんでした"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    private func startWatching(url: URL) {
        stopWatching()
        let fd = open(url.path, O_EVTONLY)
        guard fd >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .delete],
            queue: .main
        )
        source.setEventHandler { [weak self, weak source] in
            guard let self else { return }
            let flags = source?.data ?? []
            if flags.contains(.rename) || flags.contains(.delete) {
                // vim等の atomic write に対応：ファイルが置き換えられたら再監視
                self.stopWatching()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.reload()
                    self.startWatching(url: url)
                }
            } else {
                self.reloadWorkItem?.cancel()
                let item = DispatchWorkItem { [weak self] in self?.reload() }
                self.reloadWorkItem = item
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: item)
            }
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        fileWatcher = source
    }

    private func stopWatching() {
        fileWatcher?.cancel()
        fileWatcher = nil
    }

    func openFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = Self.markdownExtensions.compactMap { UTType(filenameExtension: $0) }
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.title = "Markdownファイルを開く"

        guard panel.runModal() == .OK, let url = panel.url else { return }
        openFile(url: url)
    }

    nonisolated static let defaultCSS: String = {
        guard let url = Bundle.module.url(forResource: "markdown", withExtension: "css"),
              let css = try? String(contentsOf: url, encoding: .utf8) else {
            return ""
        }
        return css
    }()

    var effectiveCSS: String {
        customCSS ?? Self.defaultCSS
    }

    func resetCSS() {
        customCSS = nil
    }
}
