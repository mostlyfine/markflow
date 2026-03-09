import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            if appState.markdownSource.isEmpty {
                placeholderView
            } else {
                MarkdownWebView(
                    markdown: appState.markdownSource,
                    baseURL: appState.fileURL?.deletingLastPathComponent()
                )
            }
        }
        .frame(minWidth: 700, minHeight: 500)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    appState.openFile()
                } label: {
                    Label("開く", systemImage: "folder")
                }
            }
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
            Button("ファイルを選択...") {
                appState.openFile()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
