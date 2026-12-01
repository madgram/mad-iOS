import Foundation

public enum MadTranscriptionLanguages {
    public struct Item {
        public let code: String
        public let title: String
    }

    public static let all: [Item] = [
        Item(code: "", title: ""),
        Item(code: "ru-RU", title: "Русский"),
        Item(code: "uk-UA", title: "Українська"),
        Item(code: "en-US", title: "English"),
        Item(code: "de-DE", title: "Deutsch"),
        Item(code: "es-ES", title: "Español"),
        Item(code: "fr-FR", title: "Français"),
        Item(code: "it-IT", title: "Italiano"),
        Item(code: "pt-BR", title: "Português"),
        Item(code: "tr-TR", title: "Türkçe"),
        Item(code: "pl-PL", title: "Polski")
    ]

    public static func code(at index: Int32) -> String? {
        guard index > 0, Int(index) < all.count else {
            return nil
        }
        return all[Int(index)].code
    }
}
