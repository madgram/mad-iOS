import XCTest
import TelegramCore
import MadgramText

final class MadChangelogMarkdownTests: XCTestCase {
    func testBlocksAndToggles() {
        let source = """
        # что нового
        абзац с [ссылкой](mad://ghost)

        ## раздел
        - пункт
        - [ ] без уведомлений {silent}
        - [x] статичная

        +++ прочее
        - внутри
        - [ ] не живая {hide}
        +++
        ---
        [^1]: сноска
        > цитата
        > — подпись
        """
        let document = MadChangelogMarkdown.parse(source)
        XCTAssertEqual(document.blocks.count, 8)
        XCTAssertEqual(document.blocks[0], .heading(text: .plain("что нового"), level: 1))
        XCTAssertEqual(document.blocks[1], .paragraph(.concat([.plain("абзац с "), .url(text: .plain("ссылкой"), url: "mad://ghost", webpageId: nil)])))
        XCTAssertEqual(document.blocks[3], .list(items: [
            .text(.plain("пункт"), nil, nil),
            .text(.plain("без уведомлений"), nil, false),
            .text(.plain("статичная"), nil, true)
        ], ordered: false))
        XCTAssertEqual(document.toggles, [[3, 1]: "silent"])
        guard case let .details(title, blocks, expanded) = document.blocks[4] else {
            return XCTFail()
        }
        XCTAssertEqual(title, .plain("прочее"))
        XCTAssertFalse(expanded)
        XCTAssertEqual(blocks.count, 1)
        XCTAssertEqual(document.blocks[5], .divider)
        XCTAssertEqual(document.blocks[6], .footer(.concat([.superscript(.plain("1")), .plain(" "), .plain("сноска")])))
        XCTAssertEqual(document.blocks[7], .pullQuote(text: .plain("цитата"), caption: .plain("подпись")))
    }

    func testInline() {
        XCTAssertEqual(MadChangelogMarkdown.inline("**a** *b* `c` ~~d~~ ||e|| ^1^"), .concat([
            .bold(.plain("a")), .plain(" "), .italic(.plain("b")), .plain(" "), .fixed(.plain("c")), .plain(" "),
            .strikethrough(.plain("d")), .plain(" "), .textSpoiler(text: .plain("e")), .plain(" "), .superscript(.plain("1"))
        ]))
        XCTAssertEqual(MadChangelogMarkdown.inline("![🎧](5346074681004801565) spotify"), .concat([.textCustomEmoji(fileId: 5346074681004801565, alt: "🎧"), .plain(" spotify")]))
        XCTAssertEqual(MadChangelogMarkdown.inline("snake_case_word"), .plain("snake_case_word"))
        XCTAssertEqual(MadChangelogMarkdown.inline("\\*не курсив\\*"), .plain("*не курсив*"))
        XCTAssertEqual(MadChangelogMarkdown.inline("**незакрытый"), .plain("**незакрытый"))
    }

    func testTable() {
        let document = MadChangelogMarkdown.parse("| a | b |\n|---|---|\n| c | d |")
        guard case let .table(_, rows, _, _, _) = document.blocks.first else {
            return XCTFail()
        }
        XCTAssertEqual(rows.count, 2)
        XCTAssertTrue(rows[0].cells.allSatisfy { $0.header })
        XCTAssertFalse(rows[1].cells[0].header)
        XCTAssertEqual(rows[1].cells[1].text, .plain("d"))
    }
}
