import Markdown
import Foundation

struct HTMLRenderer: MarkupVisitor {
    typealias Result = String

    // State for GFM table rendering
    private var columnAlignments: [Table.ColumnAlignment?] = []
    private var currentColumn = 0
    private var isInTableHead = false

    static func render(markdown: String) -> String {
        let document = Document(parsing: markdown)
        var renderer = HTMLRenderer()
        return renderer.visit(document)
    }

    mutating func defaultVisit(_ markup: any Markup) -> String {
        markup.children.map { visit($0) }.joined()
    }

    // MARK: - Document

    mutating func visitDocument(_ document: Document) -> String {
        let body = document.children.map { visit($0) }.joined()
        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        \(css)
        </style>
        </head>
        <body class="markdown-body">
        \(body)
        </body>
        </html>
        """
    }

    // MARK: - Block Elements

    mutating func visitHeading(_ heading: Heading) -> String {
        let n = heading.level
        let content = heading.children.map { visit($0) }.joined()
        let id = heading.plainText
            .lowercased()
            .components(separatedBy: .whitespacesAndNewlines).joined(separator: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" }
        return "<h\(n) id=\"\(id)\">\(content)</h\(n)>\n"
    }

    mutating func visitParagraph(_ paragraph: Paragraph) -> String {
        let content = paragraph.children.map { visit($0) }.joined()
        return "<p>\(content)</p>\n"
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> String {
        let content = blockQuote.children.map { visit($0) }.joined()
        return "<blockquote>\n\(content)</blockquote>\n"
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) -> String {
        let lang = codeBlock.language.map { " class=\"language-\($0)\"" } ?? ""
        return "<pre><code\(lang)>\(esc(codeBlock.code))</code></pre>\n"
    }

    mutating func visitHTMLBlock(_ html: HTMLBlock) -> String {
        return html.rawHTML
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) -> String {
        return "<hr>\n"
    }

    // MARK: - List Elements

    mutating func visitUnorderedList(_ list: UnorderedList) -> String {
        let items = list.children.map { visit($0) }.joined()
        return "<ul>\n\(items)</ul>\n"
    }

    mutating func visitOrderedList(_ list: OrderedList) -> String {
        let start = list.startIndex
        let attr = start != 1 ? " start=\"\(start)\"" : ""
        let items = list.children.map { visit($0) }.joined()
        return "<ol\(attr)>\n\(items)</ol>\n"
    }

    mutating func visitListItem(_ listItem: ListItem) -> String {
        let children = Array(listItem.children)

        // Strip outer <p> if single paragraph (avoids double spacing)
        let content: String
        if children.count == 1, let para = children.first as? Paragraph {
            content = para.children.map { visit($0) }.joined()
        } else {
            content = children.map { visit($0) }.joined()
        }

        if let checkbox = listItem.checkbox {
            let checked = checkbox == .checked ? " checked" : ""
            return "<li><input type=\"checkbox\" disabled\(checked)> \(content)</li>\n"
        }
        return "<li>\(content)</li>\n"
    }

    // MARK: - GFM Table

    mutating func visitTable(_ table: Table) -> String {
        columnAlignments = table.columnAlignments
        let content = table.children.map { visit($0) }.joined()
        columnAlignments = []
        return "<div class=\"table-wrapper\"><table>\n\(content)</table></div>\n"
    }

    mutating func visitTableHead(_ head: Table.Head) -> String {
        isInTableHead = true
        currentColumn = 0
        let cells = head.children.map { visit($0) }.joined()
        isInTableHead = false
        return "<thead><tr>\(cells)</tr></thead>\n"
    }

    mutating func visitTableBody(_ body: Table.Body) -> String {
        let rows = body.children.map { visit($0) }.joined()
        return "<tbody>\n\(rows)</tbody>\n"
    }

    mutating func visitTableRow(_ row: Table.Row) -> String {
        currentColumn = 0
        let cells = row.children.map { visit($0) }.joined()
        return "<tr>\(cells)</tr>\n"
    }

    mutating func visitTableCell(_ cell: Table.Cell) -> String {
        let alignment = columnAlignments.indices.contains(currentColumn)
            ? columnAlignments[currentColumn] : nil
        let style = alignStyle(alignment)
        let tag = isInTableHead ? "th" : "td"
        let colspan = cell.colspan > 1 ? " colspan=\"\(cell.colspan)\"" : ""
        let content = cell.children.map { visit($0) }.joined()
        currentColumn += Int(cell.colspan)
        return "<\(tag)\(colspan)\(style)>\(content)</\(tag)>"
    }

    // MARK: - Inline Elements

    mutating func visitText(_ text: Text) -> String { esc(text.string) }

    mutating func visitEmphasis(_ emphasis: Emphasis) -> String {
        "<em>\(emphasis.children.map { visit($0) }.joined())</em>"
    }

    mutating func visitStrong(_ strong: Strong) -> String {
        "<strong>\(strong.children.map { visit($0) }.joined())</strong>"
    }

    mutating func visitStrikethrough(_ s: Strikethrough) -> String {
        "<del>\(s.children.map { visit($0) }.joined())</del>"
    }

    mutating func visitInlineCode(_ code: InlineCode) -> String {
        "<code>\(esc(code.code))</code>"
    }

    mutating func visitLink(_ link: Link) -> String {
        let href = esc(link.destination ?? "")
        let content = link.children.map { visit($0) }.joined()
        return "<a href=\"\(href)\">\(content)</a>"
    }

    mutating func visitImage(_ image: Image) -> String {
        let src = esc(image.source ?? "")
        let alt = esc(image.plainText)
        return "<img src=\"\(src)\" alt=\"\(alt)\">"
    }

    mutating func visitLineBreak(_ lb: LineBreak) -> String { "<br>\n" }
    mutating func visitSoftBreak(_ sb: SoftBreak) -> String { "\n" }
    mutating func visitInlineHTML(_ html: InlineHTML) -> String { html.rawHTML }

    // MARK: - Helpers

    private func esc(_ s: String) -> String {
        s
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private func alignStyle(_ alignment: Table.ColumnAlignment?) -> String {
        switch alignment {
        case .left:   return " style=\"text-align:left\""
        case .right:  return " style=\"text-align:right\""
        case .center: return " style=\"text-align:center\""
        case nil:     return ""
        }
    }

    // MARK: - CSS

    private var css: String { """
        *, *::before, *::after { box-sizing: border-box; }

        html { scroll-behavior: smooth; }

        body {
            font-family: -apple-system, "Helvetica Neue", Arial, sans-serif;
            font-size: 17px;
            line-height: 1.75;
            color: #1c1c1e;
            background: #fafaf9;
            max-width: 740px;
            margin: 0 auto;
            padding: 52px 36px 96px;
            word-break: break-word;
            -webkit-font-smoothing: antialiased;
            text-rendering: optimizeLegibility;
        }

        ::selection { background: #ddd6fe; color: inherit; }

        /* --- Headings --- */
        h1, h2, h3, h4, h5, h6 {
            color: #111;
            font-weight: 700;
            line-height: 1.3;
            letter-spacing: -.025em;
            margin: 2em 0 .6em;
        }
        h1 { font-size: 2.1em; margin-top: .6em; }
        h2 { font-size: 1.55em; padding-bottom: .3em; border-bottom: 1px solid #ebe9e5; }
        h3 { font-size: 1.25em; font-weight: 600; }
        h4 { font-size: 1.05em; font-weight: 600; }
        h5 { font-size: .95em;  font-weight: 600; color: #555; }
        h6 { font-size: .9em;   font-weight: 600; color: #888; }

        /* --- Body elements --- */
        p { margin: 0 0 1.2em; }

        a {
            color: #6d28d9;
            text-decoration: underline;
            text-underline-offset: 3px;
            text-decoration-thickness: 1px;
            text-decoration-color: rgba(109,40,217,.4);
            transition: color .15s, text-decoration-color .15s;
        }
        a:hover { color: #7c3aed; text-decoration-color: #7c3aed; }

        strong { font-weight: 700; }
        em     { font-style: italic; }
        del    { text-decoration: line-through; color: #9ca3af; }

        /* --- Blockquote --- */
        blockquote {
            margin: 1.6em 0;
            padding: .8em 1.2em;
            border-left: 3px solid #7c3aed;
            background: rgba(124,58,237,.05);
            border-radius: 0 8px 8px 0;
            color: #4b5563;
            font-style: italic;
        }
        blockquote > :last-child { margin-bottom: 0; }

        /* --- Inline code --- */
        code {
            font-family: "SF Mono", ui-monospace, Menlo, Consolas, monospace;
            font-size: 85%;
            padding: .15em .45em;
            background: #f0ede8;
            border-radius: 5px;
            color: #be185d;
        }

        /* --- Code block --- */
        pre {
            background: #1e1e2e;
            border-radius: 10px;
            padding: 20px 24px;
            overflow-x: auto;
            margin: 1.6em 0;
            box-shadow: 0 4px 20px rgba(0,0,0,.15);
            line-height: 1.6;
        }
        pre code {
            background: none;
            color: #cdd6f4;
            font-size: 90%;
            padding: 0;
            border-radius: 0;
        }

        /* --- Lists --- */
        ul, ol { margin: 0 0 1.2em; padding-left: 1.75em; }
        li { margin: .3em 0; }
        li > p { margin-bottom: .5em; }
        li > ul, li > ol { margin-top: .2em; margin-bottom: 0; }

        /* --- Task list --- */
        input[type="checkbox"] {
            margin-right: .5em;
            accent-color: #7c3aed;
            width: 15px;
            height: 15px;
            vertical-align: -.1em;
        }

        /* --- Table --- */
        .table-wrapper {
            overflow-x: auto;
            margin: 1.6em 0;
            border: 1px solid #e8e5e0;
            border-radius: 10px;
        }
        table {
            border-collapse: collapse;
            width: 100%;
            font-size: 94%;
        }
        th {
            background: #f5f2ed;
            font-weight: 600;
            text-align: left;
            padding: 10px 16px;
            border-bottom: 2px solid #e8e5e0;
            white-space: nowrap;
        }
        td {
            padding: 9px 16px;
            border-bottom: 1px solid #f0ece6;
        }
        tr:last-child td { border-bottom: none; }
        tr:hover td { background: rgba(0,0,0,.02); }

        /* --- HR --- */
        hr {
            border: none;
            height: 1px;
            background: linear-gradient(to right, transparent, #d1cdc7 20%, #d1cdc7 80%, transparent);
            margin: 2.5em 0;
        }

        /* --- Images --- */
        img {
            max-width: 100%;
            border-radius: 8px;
            box-shadow: 0 2px 16px rgba(0,0,0,.1);
            display: block;
            margin: 1.6em auto;
        }

        /* --- Scrollbar --- */
        ::-webkit-scrollbar { width: 7px; height: 7px; }
        ::-webkit-scrollbar-track { background: transparent; }
        ::-webkit-scrollbar-thumb { background: #d4cfc9; border-radius: 4px; }
        ::-webkit-scrollbar-thumb:hover { background: #b5b0aa; }

        /* =================== Dark Mode =================== */
        @media (prefers-color-scheme: dark) {
            body { color: #e2e8f0; background: #141414; }
            ::selection { background: #4c1d95; }

            h1, h2, h3, h4, h5, h6 { color: #f1f5f9; }
            h2  { border-bottom-color: #2a2a2a; }
            h5  { color: #94a3b8; }
            h6  { color: #64748b; }

            a   { color: #a78bfa; text-decoration-color: rgba(167,139,250,.4); }
            a:hover { color: #c4b5fd; text-decoration-color: #c4b5fd; }

            del { color: #64748b; }

            blockquote {
                border-left-color: #7c3aed;
                background: rgba(124,58,237,.12);
                color: #94a3b8;
            }

            code { background: #252525; color: #f472b6; }

            pre {
                background: #0d0d0d;
                box-shadow: 0 4px 24px rgba(0,0,0,.5);
            }

            .table-wrapper { border-color: #2a2a2a; }
            th  { background: #1e1e1e; border-bottom-color: #2a2a2a; color: #e2e8f0; }
            td  { border-bottom-color: #1e1e1e; }
            tr:hover td { background: rgba(255,255,255,.03); }

            hr  { background: linear-gradient(to right, transparent, #333 20%, #333 80%, transparent); }

            img { box-shadow: 0 2px 20px rgba(0,0,0,.5); }

            ::-webkit-scrollbar-thumb { background: #333; }
            ::-webkit-scrollbar-thumb:hover { background: #444; }
        }
    """ }
}
