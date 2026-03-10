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

### 1. Clone the repository

```bash
git clone https://github.com/yourname/markflow.git
cd markflow
```

### 2. Build & package the app

```bash
bash make_app.sh
```

This generates `dist/MarkFlow.app`.

### 3. Launch

```bash
open dist/MarkFlow.app
```

Or drag `dist/MarkFlow.app` into `/Applications`.

> **Note**
> The app is distributed with an ad-hoc signature only. On first launch, **right-click → Open** to bypass Gatekeeper manually.

---

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| `⌘ O` | Open a file |
| `⌃ R` | Reload the current file |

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
└── make_app.sh                 # Build & bundle script
```

---

## Architecture

```
File picker / Drop
        │
        ▼
    AppState              ← Monitors file changes via DispatchSource
        │ markdownSource (String)
        ▼
  HTMLRenderer            ← Parses with apple/swift-markdown → generates HTML
        │ html (String)
        ▼
  MarkdownWebView         ← Renders via WKWebView
```

### How Live Reload Works

File descriptor changes are monitored using `DispatchSource.makeFileSystemObjectSource`.

- **Regular writes** (`write` event): reload with a 150 ms debounce
- **Atomic writes** (e.g. vim) (`rename` / `delete` event): close the descriptor, then re-watch and reload after 100 ms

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
