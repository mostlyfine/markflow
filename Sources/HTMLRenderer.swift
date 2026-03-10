import Markdown
import Foundation

struct HTMLRenderer: MarkupVisitor {
    typealias Result = String

    // State for GFM table rendering
    private var columnAlignments: [Table.ColumnAlignment?] = []
    private var currentColumn = 0
    private var isInTableHead = false
    // Tracks used heading IDs for duplicate prevention
    private var headingIDCounts: [String: Int] = [:]
    // Set to true when a mermaid block is encountered
    private var hasMermaid = false
    private var externalCSS: String? = nil

    static func render(markdown: String, css: String? = nil) -> String {
        let document = Document(parsing: markdown)
        var renderer = HTMLRenderer()
        renderer.externalCSS = css
        return renderer.visit(document)
    }

    mutating func defaultVisit(_ markup: any Markup) -> String {
        markup.children.map { visit($0) }.joined()
    }

    // MARK: - Document

    mutating func visitDocument(_ document: Document) -> String {
        let body = document.children.map { visit($0) }.joined()
        let mermaidScripts = hasMermaid ? """
        <script>\(Self.mermaidJS)</script>
        <script>
        (function() {
          var isDark = window.matchMedia('(prefers-color-scheme: dark)').matches;
          mermaid.initialize({ startOnLoad: true, theme: isDark ? 'dark' : 'default' });
        })();
        </script>
        """ : ""
        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        \(externalCSS ?? Self.css)
        </style>
        </head>
        <body class="markdown-body">
        \(body)
        \(mermaidScripts)
        </body>
        </html>
        """
    }

    // MARK: - Block Elements

    mutating func visitHeading(_ heading: Heading) -> String {
        let n = heading.level
        let content = heading.children.map { visit($0) }.joined()
        let baseID: String = {
            let raw = heading.plainText
                .lowercased()
                .components(separatedBy: .whitespacesAndNewlines).joined(separator: "-")
                .filter { $0.isLetter || $0.isNumber || $0 == "-" }
            return raw.isEmpty ? "heading-\(n)" : raw
        }()
        let count = (headingIDCounts[baseID] ?? 0) + 1
        headingIDCounts[baseID] = count
        let id = count == 1 ? baseID : "\(baseID)-\(count)"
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
        if codeBlock.language?.lowercased() == "mermaid" {
            hasMermaid = true
            return "<div class=\"mermaid\">\(esc(codeBlock.code))</div>\n"
        }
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

    private static let css: String = {
        guard let url = Bundle.module.url(forResource: "markdown", withExtension: "css"),
              let content = try? String(contentsOf: url, encoding: .utf8)
        else { return "" }
        return content
    }()

    // MARK: - Mermaid JS

    private static let mermaidJS: String = {
        guard let url = Bundle.module.url(forResource: "mermaid.min", withExtension: "js"),
              let content = try? String(contentsOf: url, encoding: .utf8)
        else { return "" }
        return content
    }()
}
