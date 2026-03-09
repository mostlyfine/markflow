import SwiftUI
@preconcurrency import WebKit

final class DroppableWKWebView: WKWebView {
    var onFileDrop: ((URL) -> Void)?
    var onTargetChanged: ((Bool) -> Void)?

    private static let validExts = ["md", "markdown", "mdown"]

    private func isMarkdownFile(_ info: NSDraggingInfo) -> Bool {
        let pb = info.draggingPasteboard
        guard let urls = pb.readObjects(forClasses: [NSURL.self],
                                        options: [.urlReadingFileURLsOnly: true]) as? [URL]
        else { return false }
        return urls.first.map { Self.validExts.contains($0.pathExtension.lowercased()) } ?? false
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

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let pb = sender.draggingPasteboard
        guard let urls = pb.readObjects(forClasses: [NSURL.self],
                                        options: [.urlReadingFileURLsOnly: true]) as? [URL],
              let url = urls.first,
              Self.validExts.contains(url.pathExtension.lowercased())
        else { return super.performDragOperation(sender) }
        onTargetChanged?(false)
        onFileDrop?(url)
        return true
    }
}

struct MarkdownWebView: NSViewRepresentable {
    let markdown: String
    let baseURL: URL?
    var onFileDrop: ((URL) -> Void)? = nil
    var onTargetChanged: ((Bool) -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> DroppableWKWebView {
        let webView = DroppableWKWebView()
        webView.navigationDelegate = context.coordinator
        webView.onFileDrop = onFileDrop
        webView.onTargetChanged = onTargetChanged
        return webView
    }

    func updateNSView(_ webView: DroppableWKWebView, context: Context) {
        webView.onFileDrop = onFileDrop
        webView.onTargetChanged = onTargetChanged
        let html = HTMLRenderer.render(markdown: markdown)
        webView.loadHTMLString(html, baseURL: baseURL)
    }

    class Coordinator: NSObject, WKNavigationDelegate {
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
