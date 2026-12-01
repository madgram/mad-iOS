import Foundation

public enum MadFillerCleaner {
    private static let fillerRegex = try! NSRegularExpression(pattern: "(?i)(?<![\\p{L}\\p{N}])(?:э+м*|м{2,}|х+м+|а{2,}|ну{2,}|ну(?=\\s*(?:[,!?…]|\\.{2,}))|u+h+|u+m+|e+r+m+|a+h+|h+m+)(?![\\p{L}\\p{N}])(?:\\s*(?:,|…|\\.{2,}|-|—))*\\s*", options: [])

    public static func clean(_ text: String) -> String {
        guard !text.isEmpty else {
            return text
        }
        var result = fillerRegex.stringByReplacingMatches(in: text, options: [], range: NSRange(text.startIndex..., in: text), withTemplate: "")
        result = result.replacingOccurrences(of: "[ \\t]{2,}", with: " ", options: .regularExpression)
        result = result.replacingOccurrences(of: "[ \\t]+([,.!?…])", with: "$1", options: .regularExpression)
        result = result.replacingOccurrences(of: ",{2,}", with: ",", options: .regularExpression)
        result = result.replacingOccurrences(of: ",([.!?…])", with: "$1", options: .regularExpression)
        result = result.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ",—-")))
        if let first = text.first(where: { $0.isLetter }), first.isUppercase, let index = result.firstIndex(where: { $0.isLetter }), result[index].isLowercase {
            result.replaceSubrange(index ... index, with: String(result[index]).uppercased())
        }
        var characters = Array(result)
        var sentenceEnded = false
        for index in characters.indices {
            let character = characters[index]
            if character == "." || character == "!" || character == "?" {
                sentenceEnded = true
            } else if character.isLetter {
                if sentenceEnded && character.isLowercase {
                    characters[index] = Character(String(character).uppercased())
                }
                sentenceEnded = false
            } else if !character.isWhitespace {
                sentenceEnded = false
            }
        }
        result = String(characters)
        return result.isEmpty ? text : result
    }
}
