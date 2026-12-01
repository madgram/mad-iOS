import Foundation

public final class MadFuzzySearchIndex {
    public struct Field {
        public let text: String
        public let weight: Int

        public init(_ text: String, weight: Int) {
            self.text = text
            self.weight = weight
        }
    }

    public struct Hit: Equatable {
        public let index: Int
        public let score: Int
    }

    private var words: [[UInt32]] = []
    private var keys: [[UInt32]] = []
    private var wordIds: [String: Int] = [:]
    private var documents: [[(Int, Int)]] = []
    private var cache: [String: [UInt8]] = [:]
    private let lock = NSLock()

    public init(documents: [[Field]]) {
        for fields in documents {
            var weights: [Int: Int] = [:]
            for field in fields where !field.text.isEmpty {
                let tokens = MadFuzzySearch.tokens(field.text)
                var all = tokens
                if tokens.count > 1 {
                    for i in 0 ..< tokens.count - 1 {
                        all.append(tokens[i] + tokens[i + 1])
                    }
                }
                for token in all {
                    let id = self.wordId(token)
                    weights[id] = max(weights[id] ?? 0, field.weight)
                }
            }
            self.documents.append(weights.map { ($0.key, $0.value) })
        }
    }

    public var count: Int {
        return self.documents.count
    }

    private func wordId(_ token: String) -> Int {
        if let id = self.wordIds[token] {
            return id
        }
        let id = self.words.count
        self.words.append(MadFuzzySearch.scalars(token))
        self.keys.append(MadFuzzySearch.key(token))
        self.wordIds[token] = id
        return id
    }

    public func search(_ query: String) -> [Hit] {
        self.lock.lock()
        defer {
            self.lock.unlock()
        }
        var scores: [Int: Int] = [:]
        for (text, base) in MadFuzzySearch.queryVariants(query) {
            for hit in self.search(terms: MadFuzzySearch.terms(text, base: base)) {
                scores[hit.index] = max(scores[hit.index] ?? 0, hit.score)
            }
        }
        if self.cache.count > 64 {
            self.cache.removeAll()
        }
        return scores.map { Hit(index: $0.key, score: $0.value) }.sorted(by: { lhs, rhs in
            if lhs.score != rhs.score {
                return lhs.score > rhs.score
            }
            return lhs.index < rhs.index
        })
    }

    private func search(terms: [MadFuzzySearch.Term]) -> [Hit] {
        if terms.isEmpty {
            return []
        }
        var levels: [[UInt8]] = []
        for term in terms {
            let cacheKey = "\(term.base):\(term.token)"
            let termLevels: [UInt8]
            if let cached = self.cache[cacheKey] {
                termLevels = cached
            } else {
                termLevels = self.match(term)
                self.cache[cacheKey] = termLevels
            }
            if !termLevels.contains(where: { $0 != 0 }) {
                return []
            }
            levels.append(termLevels)
        }
        var result: [Hit] = []
        for (index, document) in self.documents.enumerated() {
            var total = 0
            var matched = true
            for termLevels in levels {
                var best = 0
                for (wordId, weight) in document {
                    let level = Int(termLevels[wordId])
                    if level != 0 {
                        best = max(best, level * weight)
                    }
                }
                if best == 0 {
                    matched = false
                    break
                }
                total += best
            }
            if matched {
                result.append(Hit(index: index, score: total))
            }
        }
        return result
    }

    private func match(_ term: MadFuzzySearch.Term) -> [UInt8] {
        var result = [UInt8](repeating: 0, count: self.words.count)
        for id in 0 ..< self.words.count {
            let word = self.words[id]
            let key = self.keys[id]
            var best = 0
            for variant in term.variants {
                if variant.level <= best {
                    continue
                }
                if MadFuzzySearch.hasPrefix(word, variant.text) {
                    best = variant.level
                    continue
                }
                if MadFuzzySearch.hasPrefix(key, variant.key) {
                    best = max(best, variant.level - 2)
                    continue
                }
                if variant.text.count >= 4 && MadFuzzySearch.contains(word, variant.text) {
                    best = max(best, variant.level - 3)
                    continue
                }
                if variant.typoLimit > 0 && best < 5 && MadFuzzySearch.mayBeTypo(variant.key, key, limit: variant.typoLimit), let distance = MadFuzzySearch.prefixDistance(variant.key, key, limit: variant.typoLimit) {
                    best = max(best, 5 - distance)
                }
            }
            result[id] = UInt8(max(0, best))
        }
        return result
    }
}

public enum MadFuzzySearch {
    struct Variant {
        let text: [UInt32]
        let key: [UInt32]
        let level: Int
        let typoLimit: Int
    }

    struct Term {
        let token: String
        let base: Int
        let variants: [Variant]
    }

    static func scalars(_ string: String) -> [UInt32] {
        return string.unicodeScalars.map { $0.value }
    }

    static let stopWords: Set<String> = Set(MadFuzzySearch.rawStopWords.map { MadFuzzySearch.normalize($0) })

    static let rawStopWords: [String] = [
        "в", "во", "на", "и", "а", "с", "со", "к", "ко", "по", "для", "из", "у", "о", "об", "от", "за", "как", "где", "что", "чтобы", "это", "мне", "меня", "я", "хочу", "можно", "the", "a", "an", "of", "in", "on", "to", "for", "and", "how", "where", "my", "із", "та", "де", "як"
    ]

    static let synonymGroups: [[String]] = MadFuzzySearch.rawSynonymGroups.map { group in
        var seen = Set<String>()
        return group.map { MadFuzzySearch.normalize($0) }.filter { seen.insert($0).inserted }
    }

    static let synonymScalars: [[[UInt32]]] = MadFuzzySearch.synonymGroups.map { $0.map { MadFuzzySearch.scalars($0) } }

    static let synonymKeys: [[[UInt32]]] = MadFuzzySearch.synonymGroups.map { $0.map { MadFuzzySearch.key($0) } }

    static let rawSynonymGroups: [[String]] = [
        ["плашк", "капсул", "бейдж", "badge", "значок", "пилюл", "pill", "лейбл", "label", "метк", "полоск", "панел", "panel", "bar", "бар"],
        ["статус", "status", "статусбар", "statusbar"],
        ["скрыв", "скрыт", "убра", "убир", "спрят", "прят", "hide", "hidden", "приховати", "сховати"],
        ["отключ", "выключ", "disable", "вимкн"],
        ["показ", "show", "отображ", "видн", "видим"],
        ["реклам", "ads", "advert", "спонсор", "sponsor", "промо", "promo", "promoted"],
        ["удален", "удалён", "удаля", "deleted", "delete", "стерт", "стёрт"],
        ["номер", "телефон", "phone", "number"],
        ["онлайн", "online", "сети", "offline", "офлайн", "оффлайн"],
        ["призрак", "ghost", "невидим", "инкогнито", "incognito", "стелс", "stealth", "привид"],
        ["прочит", "прочтен", "прочтён", "read", "галочк", "чек"],
        ["печата", "typing", "набор"],
        ["истори", "stories", "story", "сторис", "сторисы"],
        ["кружк", "кружоч", "round", "видеосообщ"],
        ["голосов", "войс", "voice", "гс", "аудиосообщ"],
        ["перевод", "translat", "переклад"],
        ["расшифров", "transcri", "транскрип"],
        ["тем", "theme", "оформлен", "дизайн", "design", "стиль", "style"],
        ["шрифт", "font"],
        ["батаре", "заряд", "энерг", "battery", "power", "щадящ", "эконом", "энергосбер"],
        ["камер", "camera"],
        ["премиум", "premium", "прем"],
        ["пароль", "password", "пин", "pin", "пинкод", "код", "faceid", "touchid", "face", "фейс", "touch", "тач", "блокир", "lock", "замок", "passcode"],
        ["кошел", "wallet", "ton", "тон", "крипт", "crypto"],
        ["ид", "id", "айди", "идентификатор", "identifier"],
        ["дц", "dc", "датацентр", "datacenter"],
        ["секунд", "seconds", "время", "time", "часы"],
        ["ссылк", "link", "url", "линк"],
        ["спойлер", "spoiler"],
        ["уточк", "утк", "duck", "компаньон", "companion", "питомец", "pet"],
        ["закреп", "pinned"],
        ["иноагент", "foreign", "агент"],
        ["бот", "bot"],
        ["кеш", "кэш", "cache", "хранилищ", "storage", "память", "место", "memory"],
        ["уведомлен", "notification", "пуш", "push", "оповещ", "звук", "sound", "сповіщ"],
        ["язык", "language", "мова"],
        ["прокси", "proxy", "впн", "vpn", "mtproto"],
        ["сесси", "session", "устройств", "device", "авторизац"],
        ["аккаунт", "акк", "account", "профил", "profile"],
        ["папк", "folder", "фолдер"],
        ["стикер", "sticker", "эмодзи", "emoji", "смайл"],
        ["обои", "wallpaper", "фон", "background"],
        ["подарк", "подарок", "gift", "гифт"],
        ["звезд", "звёзд", "stars", "star"],
        ["реакци", "reaction"],
        ["пересыл", "пересла", "forward", "репост", "repost"],
        ["архив", "archive"],
        ["фильтр", "filter"],
        ["ии", "ai", "нейросет", "нейронк", "gpt", "chatgpt", "claude", "агент"],
        ["аватар", "аватарк", "avatar", "аву", "авка"],
        ["анимац", "animation", "движен", "motion"],
        ["день", "рожден", "birthday", "др"],
        ["домен", "domain", "dns"],
        ["резерв", "бэкап", "бекап", "backup", "экспорт", "export", "импорт", "import"],
        ["нового", "новое", "changelog", "whats", "обновлен", "update"]
    ]

    static let ruLayout: [Character] = Array("йцукенгшщзхъфывапролджэячсмитьбюё")
    static let enLayout: [Character] = Array("qwertyuiop[]asdfghjkl;'zxcvbnm,.`")

    public static func normalize(_ string: String) -> String {
        return string.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil).lowercased()
    }

    public static func tokens(_ string: String) -> [String] {
        let normalized = self.normalize(string)
        let scalars = normalized.unicodeScalars
        if scalars.contains(where: { self.needsTokenizer($0.value) }) {
            return self.tokenizerTokens(normalized)
        }
        var result: [String] = []
        var seen = Set<String>()
        var current = String.UnicodeScalarView()
        func flush() {
            if !current.isEmpty {
                let token = String(current)
                if seen.insert(token).inserted {
                    result.append(token)
                }
                current = String.UnicodeScalarView()
            }
        }
        for scalar in scalars {
            if CharacterSet.alphanumerics.contains(scalar) {
                current.append(scalar)
            } else if !CharacterSet.nonBaseCharacters.contains(scalar) {
                flush()
            }
        }
        flush()
        return result
    }

    static func needsTokenizer(_ value: UInt32) -> Bool {
        return (0x3040 ... 0x30FF).contains(value) || (0x3400 ... 0x9FFF).contains(value) || (0xAC00 ... 0xD7AF).contains(value) || (0x0E00 ... 0x0E7F).contains(value)
    }

    static func tokenizerTokens(_ normalized: String) -> [String] {
        let nsString = normalized as NSString
        let tokenizer = CFStringTokenizerCreate(kCFAllocatorDefault, nsString, CFRangeMake(0, nsString.length), UInt(kCFStringTokenizerUnitWord), CFLocaleCopyCurrent())
        var result: [String] = []
        var seen = Set<String>()
        var tokenType = CFStringTokenizerAdvanceToNextToken(tokenizer)
        while tokenType != [] {
            let range = CFStringTokenizerGetCurrentTokenRange(tokenizer)
            if range.location >= 0 && range.length > 0 {
                let token = String(String.UnicodeScalarView(nsString.substring(with: NSMakeRange(range.location, range.length)).unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }))
                if !token.isEmpty && seen.insert(token).inserted {
                    result.append(token)
                }
            }
            tokenType = CFStringTokenizerAdvanceToNextToken(tokenizer)
        }
        return result
    }

    static func queryVariants(_ query: String) -> [(String, Int)] {
        var result: [(String, Int)] = [(query, 10)]
        let lowered = query.lowercased()
        let letters = lowered.filter { $0.isLetter }
        if letters.isEmpty {
            return result
        }
        let isLatin = letters.allSatisfy { $0.isASCII }
        let isCyrillic = letters.allSatisfy { ("а"..."я").contains($0) || $0 == "ё" }
        if isLatin {
            let swapped = self.swapLayout(lowered, from: self.enLayout, to: self.ruLayout)
            if swapped != lowered {
                result.append((swapped, 9))
            }
        } else if isCyrillic {
            let swapped = self.swapLayout(lowered, from: self.ruLayout, to: self.enLayout)
            if swapped != lowered {
                result.append((swapped, 9))
            }
        }
        return result
    }

    static func swapLayout(_ string: String, from: [Character], to: [Character]) -> String {
        var map: [Character: Character] = [:]
        for (index, character) in from.enumerated() where index < to.count {
            map[character] = to[index]
        }
        return String(string.map { map[$0] ?? $0 })
    }

    static func terms(_ query: String, base: Int) -> [Term] {
        let tokens = self.tokens(query)
        let meaningful = tokens.filter { !self.stopWords.contains($0) }
        let used = meaningful.isEmpty ? tokens : meaningful
        return used.map { token in
            let key = self.key(token)
            var variants = [Variant(text: self.scalars(token), key: key, level: base, typoLimit: self.typoLimit(token))]
            var added = Set<String>([token])
            for (groupIndex, group) in self.synonymGroups.enumerated() {
                guard let exact = self.groupMatch(groupIndex, token: token, key: key) else {
                    continue
                }
                let level = exact ? base - 4 : 2
                for (stemIndex, stem) in group.enumerated() where !added.contains(stem) {
                    added.insert(stem)
                    variants.append(Variant(text: self.synonymScalars[groupIndex][stemIndex], key: self.synonymKeys[groupIndex][stemIndex], level: level, typoLimit: 0))
                }
            }
            return Term(token: token, base: base, variants: variants)
        }
    }

    static func groupMatch(_ groupIndex: Int, token: String, key: [UInt32]) -> Bool? {
        let group = self.synonymGroups[groupIndex]
        var fuzzy = false
        for (stemIndex, stem) in group.enumerated() {
            if stem == token {
                return true
            }
            if stem.count >= 3 && token.hasPrefix(stem) {
                return true
            }
            if token.count >= 3 && stem.hasPrefix(token) {
                return true
            }
            if !fuzzy && stem.count >= 5 {
                let limit = min(self.typoLimit(token), stem.count >= 8 ? 2 : 1)
                if limit > 0 && self.prefixDistance(self.synonymKeys[groupIndex][stemIndex], key, limit: limit) != nil {
                    fuzzy = true
                }
            }
        }
        return fuzzy ? false : nil
    }

    static func typoLimit(_ token: String) -> Int {
        let count = token.count
        if count >= 8 {
            return 2
        } else if count >= 5 {
            return 1
        } else {
            return 0
        }
    }

    static let transliteration: [UInt32: [UInt32]] = {
        let source: [Character: String] = [
            "а": "a", "б": "b", "в": "v", "г": "g", "д": "d", "е": "e", "ё": "e", "ж": "zh", "з": "z", "и": "i", "й": "i",
            "к": "k", "л": "l", "м": "m", "н": "n", "о": "o", "п": "p", "р": "r", "с": "s", "т": "t", "у": "u", "ф": "f",
            "х": "h", "ц": "ts", "ч": "ch", "ш": "sh", "щ": "sch", "ъ": "", "ы": "i", "ь": "", "э": "e", "ю": "iu", "я": "ia",
            "і": "i", "ї": "i", "є": "e", "ґ": "g"
        ]
        var result: [UInt32: [UInt32]] = [:]
        for (character, latin) in source {
            if let scalar = character.unicodeScalars.first {
                result[scalar.value] = latin.unicodeScalars.map { $0.value }
            }
        }
        return result
    }()

    static func key(_ token: String) -> [UInt32] {
        var latin: [UInt32] = []
        for scalar in token.unicodeScalars {
            if let mapped = self.transliteration[scalar.value] {
                latin.append(contentsOf: mapped)
            } else {
                latin.append(scalar.value)
            }
        }
        let h: UInt32 = 0x68, k: UInt32 = 0x6B, s: UInt32 = 0x73, f: UInt32 = 0x66, v: UInt32 = 0x76, i: UInt32 = 0x69
        var replaced: [UInt32] = []
        replaced.reserveCapacity(latin.count)
        var index = 0
        while index < latin.count {
            let scalar = latin[index]
            let next: UInt32 = index + 1 < latin.count ? latin[index + 1] : 0
            switch scalar {
            case 0x70 where next == h:
                replaced.append(f)
                index += 2
            case k where next == h:
                replaced.append(h)
                index += 2
            case 0x63 where next == k:
                replaced.append(k)
                index += 2
            case 0x78:
                replaced.append(k)
                replaced.append(s)
                index += 1
            case 0x71:
                replaced.append(k)
                index += 1
            case 0x77:
                replaced.append(v)
                index += 1
            case 0x79:
                replaced.append(i)
                index += 1
            default:
                replaced.append(scalar)
                index += 1
            }
        }
        var result: [UInt32] = []
        result.reserveCapacity(replaced.count)
        index = 0
        while index < replaced.count {
            var run = 1
            while index + run < replaced.count && replaced[index + run] == replaced[index] {
                run += 1
            }
            for _ in 0 ..< (run == 2 ? 1 : run) {
                result.append(replaced[index])
            }
            index += run
        }
        return result
    }

    static func contains(_ value: [UInt32], _ part: [UInt32]) -> Bool {
        if part.isEmpty || part.count > value.count {
            return false
        }
        let first = part[0]
        var start = 0
        while start + part.count <= value.count {
            if value[start] == first {
                var matches = true
                for offset in 1 ..< part.count where value[start + offset] != part[offset] {
                    matches = false
                    break
                }
                if matches {
                    return true
                }
            }
            start += 1
        }
        return false
    }

    static func mayBeTypo(_ query: [UInt32], _ word: [UInt32], limit: Int) -> Bool {
        if query.count < 2 || word.count < 2 || word.count + limit < query.count {
            return false
        }
        return word[0] == query[0] || word[0] == query[1] || word[1] == query[0]
    }

    static func hasPrefix(_ value: [UInt32], _ prefix: [UInt32]) -> Bool {
        if prefix.isEmpty || prefix.count > value.count {
            return false
        }
        for i in 0 ..< prefix.count where value[i] != prefix[i] {
            return false
        }
        return true
    }

    static func prefixDistance(_ query: [UInt32], _ word: [UInt32], limit: Int) -> Int? {
        let m = query.count
        if m == 0 || word.count + limit < m {
            return nil
        }
        let n = min(word.count, m + limit)
        if n == 0 {
            return nil
        }
        var previous2 = [Int](repeating: 0, count: n + 1)
        var previous = Array(0 ... n)
        var current = [Int](repeating: 0, count: n + 1)
        for i in 1 ... m {
            current[0] = i
            var rowMinimum = i
            for j in 1 ... n {
                let cost = query[i - 1] == word[j - 1] ? 0 : 1
                var value = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
                if i > 1 && j > 1 && query[i - 1] == word[j - 2] && query[i - 2] == word[j - 1] {
                    value = min(value, previous2[j - 2] + 1)
                }
                current[j] = value
                rowMinimum = min(rowMinimum, value)
            }
            if rowMinimum > limit {
                return nil
            }
            let recycled = previous2
            previous2 = previous
            previous = current
            current = recycled
        }
        let best = previous.min() ?? limit + 1
        return best <= limit ? best : nil
    }
}
