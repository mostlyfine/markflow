import SwiftUI
@preconcurrency import WebKit

final class DroppableWKWebView: WKWebView {
    var onFileDrop: ((URL) -> Void)?
    var onTargetChanged: ((Bool) -> Void)?

    private func isMarkdownFile(_ info: NSDraggingInfo) -> Bool {
        let pb = info.draggingPasteboard
        guard let urls = pb.readObjects(forClasses: [NSURL.self],
                                        options: [.urlReadingFileURLsOnly: true]) as? [URL]
        else { return false }
        return urls.first.map { AppState.markdownExtensions.contains($0.pathExtension.lowercased()) } ?? false
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if isMarkdownFile(sender) {
            onTargetChanged?(true)
            return .copy
        }
        return super.draggingEntered(sender)
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        if isMarkdownFile(sender) { return .copy }
        return super.draggingUpdated(sender)
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        onTargetChanged?(false)
        super.draggingExited(sender)
    }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        isMarkdownFile(sender) || super.prepareForDragOperation(sender)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let pb = sender.draggingPasteboard
        guard let urls = pb.readObjects(forClasses: [NSURL.self],
                                        options: [.urlReadingFileURLsOnly: true]) as? [URL],
              let url = urls.first,
              AppState.markdownExtensions.contains(url.pathExtension.lowercased())
        else { return super.performDragOperation(sender) }
        onTargetChanged?(false)
        onFileDrop?(url)
        return true
    }
}

struct MarkdownWebView: NSViewRepresentable {
    let markdown: String
    var css: String? = nil
    let baseURL: URL?
    var onFileDrop: ((URL) -> Void)? = nil
    var onTargetChanged: ((Bool) -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> DroppableWKWebView {
        let webView = DroppableWKWebView()
        // WKWebView の既存ドラッグ登録型にファイルURLを追加（上書きしない）
        let existing = webView.registeredDraggedTypes
        if !existing.contains(.fileURL) {
            webView.registerForDraggedTypes(existing + [.fileURL])
        }
        webView.navigationDelegate = context.coordinator
        webView.onFileDrop = onFileDrop
        webView.onTargetChanged = onTargetChanged
        return webView
    }

    func updateNSView(_ webView: DroppableWKWebView, context: Context) {
        webView.onFileDrop = onFileDrop
        webView.onTargetChanged = onTargetChanged
        let html = HTMLRenderer.render(markdown: markdown, css: css)
        guard html != context.coordinator.lastRenderedHTML else { return }
        context.coordinator.lastRenderedHTML = html
        webView.loadHTMLString(html, baseURL: baseURL)
    }

    class Coordinator: NSObject, WKNavigationDelegate {
        var lastRenderedHTML: String?

        func webView(
            _ webView: WKWebView,
            decidePolicyFor action: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard action.navigationType == .linkActivated,
                  let url = action.request.url else {
                decisionHandler(.allow)
                return
            }
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
        }
    }
}
