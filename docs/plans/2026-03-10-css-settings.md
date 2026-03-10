# CSS設定画面 実装計画

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** メニューの「設定...」(⌘,)から開けるCSS編集シートパネルを追加し、カスタムCSSをUserDefaultsに保存してMarkdownプレビューに反映する。

**Architecture:** `AppState`にカスタムCSS管理ロジックを追加し、`HTMLRenderer`にCSSを外部注入できるよう変更。`CSSSettingsView`をシートとして表示し、Save/Cancel/ResetボタンでUserDefaultsを操作する。

**Tech Stack:** SwiftUI, AppKit, UserDefaults, Swift Package Manager (swift build でビルド確認)

---

### Task 1: AppState にカスタムCSS管理ロジックを追加

**Files:**
- Modify: `Sources/AppState.swift`

**Step 1: `customCSS`プロパティ、`effectiveCSS`、`resetCSS()`を追加**

`Sources/AppState.swift` の `@Published var fileURL: URL?` の後に以下を追加する:

```swift
@Published var customCSS: String? {
    didSet {
        if let css = customCSS {
            UserDefaults.standard.set(css, forKey: "customCSS")
        } else {
            UserDefaults.standard.removeObject(forKey: "customCSS")
        }
    }
}

var effectiveCSS: String {
    customCSS ?? Self.defaultCSS
}

static let defaultCSS: String = {
    guard let url = Bundle.module.url(forResource: "markdown", withExtension: "css"),
          let content = try? String(contentsOf: url, encoding: .utf8)
    else { return "" }
    return content
}()

func resetCSS() {
    customCSS = nil
}
```

また、`init()`を追加してUserDefaultsからロードする:

```swift
init() {
    customCSS = UserDefaults.standard.string(forKey: "customCSS")
}
```

**Step 2: ビルドして確認**

```bash
cd /Users/sawa/work/markdwn-viewer
swift build 2>&1
```

Expected: `Build complete!`

**Step 3: コミット**

```bash
git add Sources/AppState.swift
git commit -m "feat: add customCSS management to AppState"
```

---

### Task 2: HTMLRenderer に CSS 外部注入を対応

**Files:**
- Modify: `Sources/HTMLRenderer.swift`

**Step 1: `render(markdown:)`を`render(markdown:css:)`に変更**

`HTMLRenderer.swift` の `static func render(markdown: String) -> String` を以下に変更:

```swift
static func render(markdown: String, css: String? = nil) -> String {
    let document = Document(parsing: markdown)
    var renderer = HTMLRenderer()
    renderer.externalCSS = css
    return renderer.visit(document)
}
```

構造体のプロパティに`externalCSS`を追加（`hasMermaid`の後）:

```swift
private var externalCSS: String? = nil
```

`visitDocument`内の`\(Self.css)`を`\(externalCSS ?? Self.css)`に変更:

```swift
<style>
\(externalCSS ?? Self.css)
</style>
```

**Step 2: ビルドして確認**

```bash
swift build 2>&1
```

Expected: `Build complete!`

**Step 3: コミット**

```bash
git add Sources/HTMLRenderer.swift
git commit -m "feat: allow external CSS injection in HTMLRenderer"
```

---

### Task 3: MarkdownWebView に CSS を渡す

**Files:**
- Modify: `Sources/MarkdownWebView.swift`

**Step 1: `css`パラメータを追加**

`MarkdownWebView` 構造体に `css` プロパティを追加（`baseURL`の後）:

```swift
var css: String? = nil
```

`updateNSView`内の`HTMLRenderer.render(markdown: markdown)`を変更:

```swift
let html = HTMLRenderer.render(markdown: markdown, css: css)
```

**Step 2: ContentView を更新**

`Sources/ContentView.swift` の `MarkdownWebView(...)` 呼び出しに `css` を追加:

```swift
MarkdownWebView(
    markdown: appState.markdownSource,
    css: appState.effectiveCSS,
    baseURL: appState.fileURL?.deletingLastPathComponent(),
    onFileDrop: { url in appState.openFile(url: url) },
    onTargetChanged: { isTargeted = $0 }
)
```

**Step 3: ビルドして確認**

```bash
swift build 2>&1
```

Expected: `Build complete!`

**Step 4: コミット**

```bash
git add Sources/MarkdownWebView.swift Sources/ContentView.swift
git commit -m "feat: pass effective CSS to MarkdownWebView"
```

---

### Task 4: CSSSettingsView を作成

**Files:**
- Create: `Sources/CSSSettingsView.swift`

**Step 1: ファイルを作成**

```swift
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
```

**Step 2: ビルドして確認**

```bash
swift build 2>&1
```

Expected: `Build complete!`

**Step 3: コミット**

```bash
git add Sources/CSSSettingsView.swift
git commit -m "feat: add CSSSettingsView with Save/Cancel/Reset"
```

---

### Task 5: MarkFlowApp にメニューとシート表示を追加

**Files:**
- Modify: `Sources/MarkFlowApp.swift`

**Step 1: `showSettings`ステートとCommandGroupを追加**

`MarkFlowApp` 構造体に `@State` を追加:

```swift
@State private var showSettings = false
```

`.commands` ブロックに以下を追加（既存の `CommandGroup(after: .newItem)` の後）:

```swift
CommandGroup(replacing: .appSettings) {
    Button("設定...") {
        showSettings = true
    }
    .keyboardShortcut(",", modifiers: .command)
}
```

`WindowGroup` 内の `ContentView()` に `.sheet` を追加:

```swift
ContentView()
    .environmentObject(appState)
    .frame(minWidth: 700, minHeight: 500)
    .onAppear {
        appDelegate.appState = appState
    }
    .sheet(isPresented: $showSettings) {
        CSSSettingsView(isPresented: $showSettings)
            .environmentObject(appState)
    }
```

**Step 2: ビルドして確認**

```bash
swift build 2>&1
```

Expected: `Build complete!`

**Step 3: コミット**

```bash
git add Sources/MarkFlowApp.swift
git commit -m "feat: add CSS settings menu item and sheet presentation"
```

---

## 動作確認チェックリスト

- [ ] アプリを起動し、メニューバーから「設定...」（⌘,）を選択するとシートが開く
- [ ] TextEditorにデフォルトのCSSが表示される
- [ ] CSSを編集して「Save」を押すとプレビューに即反映される
- [ ] 「Cancel」を押すと変更が破棄されてシートが閉じる
- [ ] 「Reset」を押すとTextEditorがデフォルトCSSに戻る（まだ保存はされない）
- [ ] 一度カスタムCSSを保存してアプリを再起動しても設定が保持されている
