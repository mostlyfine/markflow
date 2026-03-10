# CSS設定画面 設計ドキュメント

## 概要

MarkFlowアプリにCSS編集用の設定画面を追加する。メニューの「設定...」（⌘,）から開け、Save/Cancel/Resetボタンを持つシートパネルとして実装する。

## 要件

- メニューバーの「設定...」（⌘,）から設定画面を開く
- CSSをTextEditorで直接編集できる
- **Save**: 変更をUserDefaultsに保存し、即座にプレビューに反映
- **Cancel**: 変更を破棄してシートを閉じる
- **Reset**: バンドルのデフォルトCSS（`markdown.css`）に戻す

## アーキテクチャ

### 新規ファイル

**`Sources/CSSSettingsView.swift`**
- `TextEditor`でCSS文字列を編集するシートビュー
- `@State var draftCSS: String` で編集中のCSS保持
- Save / Cancel / Reset の3ボタン

### 変更ファイル

**`Sources/AppState.swift`**
- `@Published var customCSS: String?` — UserDefaultsとバインド
- `effectiveCSS: String` — customCSSがあればそれ、なければバンドルCSS
- `resetCSS()` — UserDefaultsのカスタムCSSを削除

**`Sources/HTMLRenderer.swift`**
- `render(markdown:css:)` に変更し、CSSを外部から注入できるよう修正

**`Sources/MarkdownWebView.swift`**
- `AppState.effectiveCSS`をHTMLRendererに渡す

**`Sources/MarkFlowApp.swift`**
- `CommandGroup(replacing: .appSettings)`で「設定...」メニュー項目追加（⌘,）
- `@State var showSettings: Bool` でシート表示制御

## データフロー

```
UserDefaults["customCSS"]
      ↓
AppState.customCSS (@Published)
      ↓
AppState.effectiveCSS
      ↓
HTMLRenderer.render(markdown:css:)
      ↓
MarkdownWebView（WKWebView）
```

## UI レイアウト

```
┌─────────────────────────────────────┐
│  CSS スタイル設定                     │
│ ┌─────────────────────────────────┐ │
│ │                                 │ │
│ │  TextEditor（モノスペース）        │ │
│ │                                 │ │
│ └─────────────────────────────────┘ │
│  [Reset]          [Cancel] [Save]   │
└─────────────────────────────────────┘
```

## 技術的決定

- **保存先**: UserDefaults（キー: `customCSS`）— シンプルで確実
- **UIスタイル**: シートパネル（`.sheet`モディファイア）— macOS標準スタイル
- **Reset動作**: バンドルの`markdown.css`に完全リセット
