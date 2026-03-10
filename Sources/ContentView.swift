import SwiftUI
import UniformTypeIdentifiers

private struct WindowConfigurator: NSViewRepresentable {
    let title: String
    @Binding var window: NSWindow?
    func makeNSView(context: Context) -> NSView { NSView() }
    func updateNSView(_ view: NSView, context: Context) {
        DispatchQueue.main.async {
            view.window?.title = self.title
            if self.window !== view.window {
                self.window = view.window
            }
        }
    }
}

struct ContentView: View {
    @StateObject private var appState = AppState()
    @State private var isTargeted = false
    @State private var hostingWindow: NSWindow?

    var body: some View {
        Group {
            if appState.markdownSource.isEmpty {
                placeholderView
            } else {
                MarkdownWebView(
                    markdown: appState.markdownSource,
                    css: appState.effectiveCSS,
                    baseURL: appState.fileURL?.deletingLastPathComponent(),
                    onFileDrop: { url in appState.openFile(url: url) },
                    onTargetChanged: { isTargeted = $0 }
                )
            }
        }
        .frame(minWidth: 700, minHeight: 500)
        .overlay {
            if isTargeted {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.purple, lineWidth: 3)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.purple.opacity(0.08)))
                    .overlay {
                        VStack(spacing: 12) {
                            Image(systemName: "arrow.down.doc")
                                .font(.system(size: 48))
                                .foregroundStyle(.purple)
                            Text("ここにドロップ")
                                .font(.title2)
                                .foregroundStyle(.purple)
                        }
                    }
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            guard let provider = providers.first else { return false }
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { item, _ in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil),
                      AppState.markdownExtensions.contains(url.pathExtension.lowercased())
                else { return }
                DispatchQueue.main.async { appState.openFile(url: url) }
            }
            return true
        }
        .background(WindowConfigurator(
            title: appState.fileURL.map { "MarkFlow - \($0.lastPathComponent)" } ?? "MarkFlow",
            window: $hostingWindow
        ))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    appState.openFile()
                } label: {
                    Label("開く", systemImage: "folder")
                }
            }
        }
        .focusedSceneObject(appState)
        .sheet(isPresented: $appState.showSettings) {
            CSSSettingsView(isPresented: $appState.showSettings)
                .environmentObject(appState)
        }
        .task {
            // コールドスタート時: Apple Event で受け取ったファイルURLを消費
            if let url = AppDelegate.initialFileURL {
                AppDelegate.initialFileURL = nil
                appState.openFile(url: url)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openMarkdownFile)) { notification in
            if let window = hostingWindow, !window.isKeyWindow { return }
            guard let url = notification.userInfo?["url"] as? URL else { return }
            appState.openFile(url: url)
        }
    }

    private var placeholderView: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 72))
                .foregroundStyle(.secondary)
            Text("Markdownファイルを開く")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("ファイルをここにドラッグ＆ドロップ、または")
                .font(.callout)
                .foregroundStyle(.tertiary)
            Button("ファイルを選択...") {
                appState.openFile()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
