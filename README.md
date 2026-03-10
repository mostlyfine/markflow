# MarkFlow

> A Markdown viewer for macOS — open a file and it renders instantly

![macOS](https://img.shields.io/badge/macOS-14%2B-blue) ![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange) ![License](https://img.shields.io/badge/license-MIT-green)

---

## Features

| Feature | Description |
|---------|-------------|
| **GFM Rendering** | Full GitHub Flavored Markdown support: tables, task lists, strikethrough, and more |
| **Live Reload** | Automatically re-renders when the file is saved (supports vim's atomic write) |
| **Drag & Drop** | Drop a file from Finder onto the window to open it instantly |
| **External Links** | Links inside documents open in the default browser |
| **Image Display** | Correctly resolves relative image paths based on the file's location |

---

## Screenshots

> *(Attach drag-and-drop overlay and rendered output here)*

---

## Supported File Types

- `.md`
- `.markdown`
- `.mdown`

---

## Requirements

- **macOS 14 Sonoma** or later
- **Xcode 15 / Swift 5.9** or later *(build only)*

---

## Installation

### Option 1: Homebrew（推奨）

```bash
brew install mostlyfine/markflow/markflow
```

> **注意**: Ad-hoc署名のため、初回起動時にGatekeeperの警告が表示されます。
> **右クリック → 開く** を選択して起動してください。
> またはターミナルで以下を実行して隔離属性を解除できます：
> ```bash
> xattr -dr com.apple.quarantine /Applications/MarkFlow.app
> ```

### Option 2: 手動インストール

1. [Releases](https://github.com/mostlyfine/markflow/releases) から `MarkFlow.dmg` をダウンロード
2. DMGを開いて `MarkFlow.app` を `/Applications` にドラッグ
3. 初回起動時は **右クリック → 開く** でGatekeeperを回避

### Option 3: ソースからビルド

1. リポジトリをクローン
2. `bash scripts/build_release.sh` を実行（`dist/MarkFlow.dmg` が生成される）

---

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| `⌘ O` | Open a file |
| `⌘ T` | Open a new tab |
| `⌘ R` | Reload the current file |

---

## Project Structure

```
markflow/
├── Sources/
│   ├── MarkFlowApp.swift       # Entry point & menu definitions
│   ├── AppState.swift          # File management & file watcher
│   ├── ContentView.swift       # Main UI (including drop target)
│   ├── MarkdownWebView.swift   # WKWebView wrapper (drag support)
│   ├── HTMLRenderer.swift      # Markdown → HTML conversion
│   └── Resources/
│       └── markdown.css        # Stylesheet for rendered output
├── AppIcon.icns
├── Info.plist
├── Package.swift
├── Package.resolved
└── scripts/
    ├── make_app.sh             # Build & bundle script (dev use)
    └── build_release.sh        # Universal Binary + DMG (release)
```

---

## Architecture

```mermaid
flowchart TD
    FP["File picker / Drop"] --> AS

    AS["**AppState**\nMonitors file changes via DispatchSource"]
    AS -->|"markdownSource: String"| HR

    HR["**HTMLRenderer**\nParses with swift-markdown → generates HTML"]
    HR -->|"html: String"| MWV

    MWV["**MarkdownWebView**\nRenders via WKWebView"]
```

### How Live Reload Works

```mermaid
flowchart LR
    FS[File System] -->|write event| DB["Debounce 150 ms"] --> RL[Reload]
    FS -->|"rename / delete event\n(atomic write e.g. vim)"| CL["Close descriptor\nRe-watch"] -->|100 ms| RL
```

---

## Dependencies

| Package | Purpose |
|---------|---------|
| [apple/swift-markdown](https://github.com/apple/swift-markdown) | Markdown parsing & AST traversal |

---

## GFM Support

- [x] Headings (with anchor IDs, duplicate prevention)
- [x] Paragraphs / Bold / Italic / Strikethrough
- [x] Inline code / Code blocks (with language class)
- [x] Links / Images
- [x] Unordered, ordered, and nested lists
- [x] Task lists (checkboxes)
- [x] GFM tables (column alignment & colspan)
- [x] Block quotes
- [x] Thematic breaks
- [x] HTML blocks / Inline HTML
- [x] Mermaid diagrams (via mermaid.js)
- [ ] Footnotes
- [ ] Syntax highlighting

---

## Build Script Details (`make_app.sh`)

```bash
swift build -c release          # Build the release binary
# Assemble dist/MarkFlow.app
codesign --sign - --force --deep dist/MarkFlow.app  # Ad-hoc signing
```

---

## License

MIT License — see [LICENSE](LICENSE) for details.
