import SwiftUI

struct CSSSettingsView: View {
    @EnvironmentObject private var appState: AppState
    @State private var draftCSS: String = ""
    @Binding var isPresented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CSS スタイル設定")
                .font(.headline)

            TextEditor(text: $draftCSS)
                .font(.system(.body, design: .monospaced))
                .frame(minHeight: 400)
                .border(Color.secondary.opacity(0.3), width: 1)

            HStack {
                Button("Reset") {
                    draftCSS = AppState.defaultCSS
                }
                Spacer()
                Button("Cancel") {
                    isPresented = false
                }
                Button("Save") {
                    appState.customCSS = draftCSS
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(minWidth: 600, minHeight: 500)
        .onAppear {
            draftCSS = appState.effectiveCSS
        }
    }
}
