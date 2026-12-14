import AppKit
import Markdown
import ImageIO

/// Markdown is parsed once into an AST; the preview is native attributed text.
struct MarkdownRenderer {
    let fontSize: CGFloat
    let baseURL: URL
    var typography = TypographySettings()
    private static let headingEnd = NSAttributedString.Key("Plainleaf.headingEnd")
    private typealias Attributes = [NSAttributedString.Key: Any]

    func render(_ source: String) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let document = Document(parsing: source)
        for child in document.children { block(child, into: result, level: 0, quote: false) }
        return result
    }

    private func attributes(size: CGFloat? = nil, mono: Bool = false, bold: Bool = false, indent: CGFloat = 0, quote: Bool = false, spacing: CGFloat = 7, before: CGFloat = 0) -> Attributes {
        let size = size ?? fontSize
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 3; style.paragraphSpacing = spacing
        style.paragraphSpacingBefore = before
        style.headIndent = indent; style.firstLineHeadIndent = indent
        return [.font: mono ? NSFont.monospacedSystemFont(ofSize: size, weight: bold ? .semibold : .regular) : NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular),
                .foregroundColor: quote ? NSColor.secondaryLabelColor : NSColor.labelColor,
                .paragraphStyle: style]
    }

    private func append(_ text: String, to out: NSMutableAttributedString, _ attrs: Attributes) {
        out.append(NSAttributedString(string: text, attributes: attrs))
    }

    private func block(_ node: any Markup, into out: NSMutableAttributedString, level: Int, quote: Bool) {
        let indent = CGFloat(level) * 22
        let attrs = attributes(indent: indent, quote: quote)
        switch node {
        case let heading as Heading:
            let index = max(0, min(5, heading.level - 1))
            let size = fontSize * [1.8, 1.5, 1.28, 1.16, 1.08, 1.0][index]
            let spacing = typography.headings[index]
            // TextKit adds the previous paragraph's trailing space to this leading space.
            let previous = out.length > 0 ? out.attribute(Self.headingEnd, at: out.length - 1, effectiveRange: nil) as? Int : nil
            let before = out.length == 0 ? 0 : max(0, spacing.before - (previous ?? 0))
            var h = attributes(size: size, bold: true, indent: indent, quote: quote,
                               spacing: CGFloat(spacing.after), before: CGFloat(before))
            inlineChildren(heading, into: out, attrs: h)
            h[Self.headingEnd] = spacing.after
            append("\n", to: out, h)
        case let paragraph as Paragraph:
            inlineChildren(paragraph, into: out, attrs: attrs); append("\n", to: out, attrs)
        case let code as CodeBlock:
            var a = attributes(size: fontSize * 0.93, mono: true, indent: indent + 12, quote: quote, spacing: 8)
            a[.backgroundColor] = NSColor.quaternaryLabelColor.withAlphaComponent(0.10)
            if let language = code.language, !language.isEmpty {
                append(language + "\n", to: out, attributes(size: fontSize * 0.8, bold: true, indent: indent + 12, quote: true))
            }
            append(code.code + (code.code.hasSuffix("\n") ? "" : "\n"), to: out, a)
        case is ThematicBreak:
            append("━━━━━━━━━━━━━━━━━━━━\n", to: out, attributes(indent: indent, quote: true))
        case let list as OrderedList:
            renderList(list, into: out, level: level, quote: quote, start: list.startIndex)
        case let list as UnorderedList:
            renderList(list, into: out, level: level, quote: quote, start: nil)
        case let quoteBlock as BlockQuote:
            for child in quoteBlock.children { block(child, into: out, level: level + 1, quote: true) }
        case let table as Table:
            renderTable(table, into: out, indent: indent)
        case let html as HTMLBlock:
            append(html.rawHTML + "\n", to: out, attributes(mono: true, indent: indent, quote: quote))
        default:
            for child in node.children { block(child, into: out, level: level, quote: quote) }
        }
    }

    private func renderList(_ list: any Markup, into out: NSMutableAttributedString, level: Int, quote: Bool, start: UInt?) {
        let attrs = attributes(indent: CGFloat(level) * 22, quote: quote, spacing: 3)
        for (index, child) in list.children.enumerated() {
            guard let item = child as? ListItem else { continue }
            let prefix: String
            switch item.checkbox {
            case .checked?: prefix = "☑  "
            case .unchecked?: prefix = "☐  "
            case nil: prefix = start.map { "\($0 + UInt(index)).  " } ?? "•  "
            }
            append(prefix, to: out, attrs)
            var first = true
            for blockNode in item.children {
                if first, let paragraph = blockNode as? Paragraph {
                    inlineChildren(paragraph, into: out, attrs: attrs); append("\n", to: out, attrs)
                } else {
                    if first { append("\n", to: out, attrs) }
                    block(blockNode, into: out, level: level + 1, quote: quote)
                }
                first = false
            }
            if first { append("\n", to: out, attrs) }
        }
    }

    private func renderTable(_ table: Table, into out: NSMutableAttributedString, indent: CGFloat) {
        let rows = [Array(table.head.children)] + table.body.children.map { Array($0.children) }
        let attrs = attributes(size: fontSize * 0.9, mono: true, indent: indent, spacing: 3)
        var rendered: [[NSAttributedString]] = []
        for row in rows {
            rendered.append(row.map { cell in
                let result = NSMutableAttributedString()
                inlineChildren(cell, into: result, attrs: attrs)
                return result
            })
        }
        let count = table.maxColumnCount
        guard count > 0 else { return }
        let widths = (0..<count).map { col in max(3, rendered.compactMap { col < $0.count ? $0[col].string.count : nil }.max() ?? 3) }
        for (rowIndex, row) in rendered.enumerated() {
            for col in 0..<count {
                let cell = col < row.count ? row[col] : NSAttributedString(string: "")
                let pad = max(0, widths[col] - cell.string.count)
                let alignment = col < table.columnAlignments.count ? table.columnAlignments[col] : nil
                let left = alignment == .right ? pad : alignment == .center ? pad / 2 : 0
                if col > 0 { append(" │ ", to: out, attrs) }
                append(String(repeating: " ", count: left), to: out, attrs)
                out.append(cell)
                append(String(repeating: " ", count: pad - left), to: out, attrs)
            }
            append("\n", to: out, attrs)
            if rowIndex == 0 { append(widths.map { String(repeating: "─", count: $0) }.joined(separator: "─┼─") + "\n", to: out, attrs) }
        }
        append("\n", to: out, attrs)
    }

    private func inlineChildren(_ node: any Markup, into out: NSMutableAttributedString, attrs: Attributes) {
        for child in node.children { inline(child, into: out, attrs: attrs) }
    }
    private func inline(_ node: any Markup, into out: NSMutableAttributedString, attrs: Attributes) {
        var a = attrs
        let font = attrs[.font] as? NSFont ?? .systemFont(ofSize: fontSize)
        switch node {
        case let text as Markdown.Text: append(text.string, to: out, a)
        case is SoftBreak: append(" ", to: out, a)
        case is LineBreak: append("\n", to: out, a)
        case is Strong:
            a[.font] = NSFontManager.shared.convert(font, toHaveTrait: .boldFontMask)
            inlineChildren(node, into: out, attrs: a)
        case is Emphasis:
            a[.font] = NSFontManager.shared.convert(font, toHaveTrait: .italicFontMask)
            inlineChildren(node, into: out, attrs: a)
        case is Strikethrough:
            a[.strikethroughStyle] = NSUnderlineStyle.single.rawValue; inlineChildren(node, into: out, attrs: a)
        case let code as InlineCode:
            a[.font] = NSFont.monospacedSystemFont(ofSize: font.pointSize * 0.93, weight: .regular)
            a[.backgroundColor] = NSColor.quaternaryLabelColor.withAlphaComponent(0.12)
            append(code.code, to: out, a)
        case let link as Markdown.Link:
            if let destination = link.destination, let url = URL(string: destination, relativeTo: baseURL)?.absoluteURL,
               ["https", "http", "mailto", "file"].contains(url.scheme?.lowercased() ?? "") {
                a[.link] = url; a[.foregroundColor] = NSColor.linkColor
                a[.underlineStyle] = NSUnderlineStyle.single.rawValue
            }
            inlineChildren(node, into: out, attrs: a)
        case let image as Markdown.Image:
            if let source = image.source, let url = URL(string: source, relativeTo: baseURL)?.absoluteURL,
               url.isFileURL, let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil),
               let cgImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, [
                   kCGImageSourceCreateThumbnailFromImageAlways: true,
                   kCGImageSourceThumbnailMaxPixelSize: 900,
                   kCGImageSourceCreateThumbnailWithTransform: true
               ] as CFDictionary) {
                let scale = min(1, 520 / CGFloat(cgImage.width), 300 / CGFloat(cgImage.height))
                let size = NSSize(width: CGFloat(cgImage.width) * scale, height: CGFloat(cgImage.height) * scale)
                let attachment = NSTextAttachment()
                attachment.image = NSImage(cgImage: cgImage, size: size)
                attachment.bounds = NSRect(origin: .zero, size: size)
                out.append(NSAttributedString(attachment: attachment))
            } else {
                a[.foregroundColor] = NSColor.secondaryLabelColor
                append("[Image: \(image.plainText)]", to: out, a)
            }
        case let html as InlineHTML: append(html.rawHTML, to: out, a)
        default: inlineChildren(node, into: out, attrs: a)
        }
    }
}
