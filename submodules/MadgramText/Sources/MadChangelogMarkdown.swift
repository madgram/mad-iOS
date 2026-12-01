import Foundation
import TelegramCore

public enum MadChangelogMarkdown {
    public struct Document {
        public let blocks: [InstantPageBlock]
        public let toggles: [[Int]: String]
    }

    public static func parse(_ source: String) -> Document {
        let lines = source.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var index = 0
        var toggles: [[Int]: String] = [:]
        let blocks = self.parseBlocks(lines, index: &index, toggles: &toggles, topLevel: true)
        return Document(blocks: blocks, toggles: toggles)
    }

    private static func parseBlocks(_ lines: [String], index: inout Int, toggles: inout [[Int]: String], topLevel: Bool) -> [InstantPageBlock] {
        var blocks: [InstantPageBlock] = []
        var paragraph: [String] = []

        func flushParagraph() {
            if !paragraph.isEmpty {
                blocks.append(.paragraph(self.inline(paragraph.joined(separator: "\n"))))
                paragraph.removeAll()
            }
        }

        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty {
                flushParagraph()
                index += 1
                continue
            }
            if trimmed.hasPrefix("+++") {
                flushParagraph()
                let rest = trimmed.dropFirst(3)
                if rest.trimmingCharacters(in: .whitespaces).isEmpty {
                    index += 1
                    if !topLevel {
                        return blocks
                    }
                    continue
                }
                let expanded = rest.hasPrefix("!")
                let title = (expanded ? rest.dropFirst() : rest).trimmingCharacters(in: .whitespaces)
                index += 1
                var nestedToggles: [[Int]: String] = [:]
                let nested = self.parseBlocks(lines, index: &index, toggles: &nestedToggles, topLevel: false)
                blocks.append(.details(title: self.inline(title), blocks: nested, expanded: expanded))
                continue
            }
            if trimmed == "---" || trimmed == "***" {
                flushParagraph()
                blocks.append(.divider)
                index += 1
                continue
            }
            if let level = self.headingLevel(trimmed) {
                flushParagraph()
                let text = trimmed.drop(while: { $0 == "#" }).trimmingCharacters(in: .whitespaces)
                blocks.append(.heading(text: self.inline(text), level: Int32(level)))
                index += 1
                continue
            }
            if trimmed.hasPrefix("[^"), let close = trimmed.range(of: "]:") {
                flushParagraph()
                let number = String(trimmed[trimmed.index(trimmed.startIndex, offsetBy: 2) ..< close.lowerBound])
                let text = trimmed[close.upperBound...].trimmingCharacters(in: .whitespaces)
                blocks.append(.footer(.concat([.superscript(.plain(number)), .plain(" "), self.inline(text)])))
                index += 1
                continue
            }
            if trimmed.hasPrefix(">") {
                flushParagraph()
                var textLines: [String] = []
                var caption: RichText = .empty
                while index < lines.count {
                    let quoteLine = lines[index].trimmingCharacters(in: .whitespaces)
                    guard quoteLine.hasPrefix(">") else {
                        break
                    }
                    let content = quoteLine.dropFirst().trimmingCharacters(in: .whitespaces)
                    if content.hasPrefix("— ") || content.hasPrefix("-- ") {
                        caption = self.inline(content.drop(while: { $0 == "—" || $0 == "-" }).trimmingCharacters(in: .whitespaces))
                    } else {
                        textLines.append(content)
                    }
                    index += 1
                }
                blocks.append(.pullQuote(text: self.inline(textLines.joined(separator: "\n")), caption: caption))
                continue
            }
            if trimmed.hasPrefix("|") {
                flushParagraph()
                var rows: [InstantPageTableRow] = []
                while index < lines.count {
                    let rowLine = lines[index].trimmingCharacters(in: .whitespaces)
                    guard rowLine.hasPrefix("|") else {
                        break
                    }
                    let cells = self.tableCells(rowLine)
                    if cells.allSatisfy({ !$0.isEmpty && $0.allSatisfy({ $0 == "-" || $0 == ":" }) }) {
                        if let last = rows.popLast() {
                            rows.append(InstantPageTableRow(cells: last.cells.map { InstantPageTableCell(text: $0.text, header: true, alignment: $0.alignment, verticalAlignment: $0.verticalAlignment, colspan: $0.colspan, rowspan: $0.rowspan) }))
                        }
                    } else {
                        rows.append(InstantPageTableRow(cells: cells.enumerated().map { cellIndex, cell in
                            InstantPageTableCell(text: self.inline(cell), header: false, alignment: cellIndex == 0 ? .left : .center, verticalAlignment: .middle, colspan: 1, rowspan: 1)
                        }))
                    }
                    index += 1
                }
                blocks.append(.table(title: .empty, rows: rows, bordered: true, striped: true, compact: true))
                continue
            }
            if let first = self.listItem(trimmed) {
                flushParagraph()
                let ordered = first.ordered
                let blockIndex = blocks.count
                var items: [InstantPageListItem] = []
                while index < lines.count {
                    let itemLine = lines[index].trimmingCharacters(in: .whitespaces)
                    guard let item = self.listItem(itemLine), item.ordered == ordered else {
                        break
                    }
                    var text = item.text
                    var checked: Bool?
                    if text.hasPrefix("[ ] ") || text.hasPrefix("[x] ") || text.hasPrefix("[X] ") {
                        checked = !text.hasPrefix("[ ]")
                        text = String(text.dropFirst(4))
                        if text.hasSuffix("}"), let open = text.range(of: " {", options: .backwards) {
                            let key = String(text[open.upperBound ..< text.index(before: text.endIndex)])
                            if !key.isEmpty && key.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }) {
                                if topLevel {
                                    toggles[[blockIndex, items.count]] = key
                                }
                                text = String(text[..<open.lowerBound])
                            }
                        }
                    }
                    items.append(.text(self.inline(text), nil, checked))
                    index += 1
                }
                blocks.append(.list(items: items, ordered: ordered))
                continue
            }
            paragraph.append(trimmed)
            index += 1
        }
        flushParagraph()
        return blocks
    }

    private static func headingLevel(_ line: String) -> Int? {
        let hashes = line.prefix(while: { $0 == "#" }).count
        guard hashes >= 1 && hashes <= 3, line.count > hashes, line[line.index(line.startIndex, offsetBy: hashes)] == " " else {
            return nil
        }
        return hashes
    }

    private static func listItem(_ line: String) -> (text: String, ordered: Bool)? {
        if line.hasPrefix("- ") || line.hasPrefix("* ") || line.hasPrefix("• ") {
            return (String(line.dropFirst(2)), false)
        }
        let digits = line.prefix(while: { $0.isNumber })
        if !digits.isEmpty, line.dropFirst(digits.count).hasPrefix(". ") {
            return (String(line.dropFirst(digits.count + 2)), true)
        }
        return nil
    }

    private static func tableCells(_ line: String) -> [String] {
        var content = Substring(line)
        if content.hasPrefix("|") {
            content = content.dropFirst()
        }
        if content.hasSuffix("|") {
            content = content.dropLast()
        }
        return content.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
    }

    public static func inline(_ source: String) -> RichText {
        let characters = Array(source)
        return self.inline(characters)
    }

    private static func inline(_ characters: [Character]) -> RichText {
        var position = 0
        var parts: [RichText] = []
        var buffer = ""

        func flush() {
            if !buffer.isEmpty {
                parts.append(.plain(buffer))
                buffer = ""
            }
        }

        func matches(_ marker: [Character], at index: Int) -> Bool {
            guard index + marker.count <= characters.count else {
                return false
            }
            for offset in 0 ..< marker.count where characters[index + offset] != marker[offset] {
                return false
            }
            return true
        }

        func findClosing(_ marker: [Character], from index: Int) -> Int? {
            var cursor = index
            while cursor < characters.count {
                if characters[cursor] == "\\" {
                    cursor += 2
                    continue
                }
                if matches(marker, at: cursor) {
                    return cursor
                }
                cursor += 1
            }
            return nil
        }

        let spans: [([Character], (RichText) -> RichText)] = [
            (Array("**"), { .bold($0) }),
            (Array("~~"), { .strikethrough($0) }),
            (Array("||"), { .textSpoiler(text: $0) }),
            (Array("__"), { .underline($0) }),
            (Array("*"), { .italic($0) }),
            (Array("_"), { .italic($0) }),
            (Array("^"), { .superscript($0) })
        ]

        outer: while position < characters.count {
            let character = characters[position]
            if character == "\\", position + 1 < characters.count {
                buffer.append(characters[position + 1])
                position += 2
                continue
            }
            if character == "`", let close = findClosing(["`"], from: position + 1) {
                flush()
                parts.append(.fixed(.plain(String(characters[(position + 1) ..< close]))))
                position = close + 1
                continue
            }
            if character == "!" || character == "[" {
                let start = character == "!" ? position + 1 : position
                if start < characters.count, characters[start] == "[", let closeText = findClosing(["]"], from: start + 1), closeText + 1 < characters.count, characters[closeText + 1] == "(", let closeUrl = findClosing([")"], from: closeText + 2) {
                    let target = String(characters[(closeText + 2) ..< closeUrl]).trimmingCharacters(in: .whitespaces)
                    if character == "!" {
                        if let fileId = Int64(target) {
                            flush()
                            parts.append(.textCustomEmoji(fileId: fileId, alt: String(characters[(start + 1) ..< closeText])))
                            position = closeUrl + 1
                            continue
                        }
                    } else if !target.isEmpty {
                        flush()
                        let text = self.inline(Array(characters[(start + 1) ..< closeText]))
                        parts.append(.url(text: text, url: target, webpageId: nil))
                        position = closeUrl + 1
                        continue
                    }
                }
            }
            for (marker, wrap) in spans where matches(marker, at: position) {
                let contentStart = position + marker.count
                guard contentStart < characters.count, characters[contentStart] != " ", let close = findClosing(marker, from: contentStart), close > contentStart else {
                    continue
                }
                if marker == ["_"] || marker == ["*"] {
                    if position > 0, characters[position - 1].isLetter || characters[position - 1].isNumber {
                        continue
                    }
                }
                flush()
                let inner = self.inline(Array(characters[contentStart ..< close]))
                parts.append(wrap(inner))
                position = close + marker.count
                continue outer
            }
            buffer.append(character)
            position += 1
        }
        flush()
        if parts.isEmpty {
            return .plain("")
        }
        return parts.count == 1 ? parts[0] : .concat(parts)
    }
}
