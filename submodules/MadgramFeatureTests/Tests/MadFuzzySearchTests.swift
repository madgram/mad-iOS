import XCTest
import MadgramText

final class MadFuzzySearchTests: XCTestCase {
    private let index = MadFuzzySearchIndex(documents: [
        [MadFuzzySearchIndex.Field("Плашка mad в статус-баре", weight: 3), MadFuzzySearchIndex.Field("Показывает капсулу MADGRAM у выреза экрана. Выключите, чтобы её скрыть.", weight: 1)],
        [MadFuzzySearchIndex.Field("Скрыть плашку закрепа", weight: 3)],
        [MadFuzzySearchIndex.Field("Режим призрака", weight: 3), MadFuzzySearchIndex.Field("ghost", weight: 2)],
        [MadFuzzySearchIndex.Field("Прокси", weight: 3), MadFuzzySearchIndex.Field("proxy", weight: 2)],
        [MadFuzzySearchIndex.Field("Уведомления и звуки", weight: 3)],
        [MadFuzzySearchIndex.Field("Использование памяти", weight: 3)],
        [MadFuzzySearchIndex.Field("Скрывать ленту историй", weight: 3)],
        [MadFuzzySearchIndex.Field("Щадящий режим", weight: 3)],
        [MadFuzzySearchIndex.Field("Face ID", weight: 3)]
    ])

    private func ids(_ query: String) -> [Int] {
        return self.index.search(query).map { $0.index }
    }

    func testExactAndPrefix() {
        XCTAssertEqual(self.ids("плашка").first, 0)
        XCTAssertEqual(self.ids("уведомл"), [4])
        XCTAssertEqual(self.ids("скрыть закреп").first, 1)
    }

    func testTypos() {
        XCTAssertTrue(self.ids("плащка").contains(0))
        XCTAssertEqual(self.ids("проски").first, 3)
        XCTAssertEqual(self.ids("увидомления").first, 4)
    }

    func testWrongKeyboardLayout() {
        XCTAssertTrue(self.ids("gkfirf").contains(0))
        XCTAssertEqual(self.ids("ghjrcb").first, 3)
    }

    func testTransliteration() {
        XCTAssertTrue(self.ids("plashka").contains(0))
        XCTAssertEqual(self.ids("proksi").first, 3)
    }

    func testCompoundWords() {
        XCTAssertEqual(self.ids("статусбар").first, 0)
        XCTAssertEqual(self.ids("faceid").first, 8)
        XCTAssertEqual(self.ids("плашка в статус баре").first, 0)
    }

    func testSynonymsAndDescriptions() {
        XCTAssertTrue(self.ids("бейдж").contains(0))
        XCTAssertEqual(self.ids("капсула").first, 0)
        XCTAssertEqual(self.ids("кеш").first, 5)
        XCTAssertEqual(self.ids("сторис").first, 6)
        XCTAssertEqual(self.ids("батарея").first, 7)
        XCTAssertTrue(self.ids("фейс айди").contains(8))
    }

    func testNoNoise() {
        XCTAssertEqual(self.ids("zzzz"), [])
        XCTAssertFalse(self.ids("уведомления").contains(0))
    }

    func testTitleOutranksDescription() {
        let index = MadFuzzySearchIndex(documents: [
            [MadFuzzySearchIndex.Field("Другое", weight: 3), MadFuzzySearchIndex.Field("Капсула", weight: 1)],
            [MadFuzzySearchIndex.Field("Капсула", weight: 3)]
        ])
        XCTAssertEqual(index.search("капсула").map { $0.index }, [1, 0])
    }
}
