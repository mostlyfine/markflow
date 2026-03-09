import SwiftUI
import AppKit
import UniformTypeIdentifiers

@MainActor
final class AppState: ObservableObject {
    @Published var markdownSource: String = ""
    @Published var fileURL: URL?

    var fileName: String { fileURL?.lastPathComponent ?? "" }

    func openFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [
            UTType(filenameExtension: "md") ?? .plainText,
            UTType(filenameExtension: "markdown") ?? .plainText,
            UTType(filenameExtension: "mdown") ?? .plainText,
        ]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.title = "Markdownファイルを開く"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            markdownSource = try String(contentsOf: url, encoding: .utf8)
            fileURL = url
            NSApp.mainWindow?.title = url.lastPathComponent
        } catch {
            let alert = NSAlert()
            alert.messageText = "ファイルを読み込めませんでした"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }
}
