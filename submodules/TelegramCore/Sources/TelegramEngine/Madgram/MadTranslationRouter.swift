import Foundation
import SwiftSignalKit

public enum MadBuildFlavor {
    #if MAD_APPSTORE
    public static let isAppStore = true
    #else
    public static let isAppStore = false
    #endif
}

enum MadTranslationRouter {
    static let telegram: Int32 = 0
    static let google: Int32 = 1
    static let apple: Int32 = 2
    static let fallbackTelegram: Int32 = 3

    static var engine: Int32 {
        let value = MadCoreFlags.translationEngine
        if MadBuildFlavor.isAppStore && value == google {
            return telegram
        }
        return value
    }

    static var fallback: Int32 {
        let value = MadCoreFlags.translationFallback
        if MadBuildFlavor.isAppStore && value == google {
            return apple
        }
        return value
    }

    static var usesCustom: Bool {
        return engine == google || engine == apple
    }

    static var fallsBackToServer: Bool {
        return usesCustom && fallback == fallbackTelegram
    }

    static var hasFallbackProvider: Bool {
        return engine == telegram && (fallback == google || fallback == apple)
    }

    private static func provider(_ value: Int32, texts: [AnyHashable: String], fromLang: String?, toLang: String) -> Signal<[AnyHashable: String]?, NoError>? {
        switch value {
        case google:
            #if MAD_APPSTORE
            return nil
            #else
            return MadGoogleTranslate.translate(texts: texts, toLang: toLang)
            #endif
        case apple:
            guard let service = engineExperimentalInternalTranslationService, let fromLang else {
                return nil
            }
            return service.translate(texts: texts, fromLang: fromLang, toLang: toLang)
        default:
            return nil
        }
    }

    private static func chain(_ values: [Int32], texts: [AnyHashable: String], fromLang: String?, toLang: String) -> Signal<[AnyHashable: String]?, NoError> {
        var result: Signal<[AnyHashable: String]?, NoError> = .single(nil)
        for value in values.reversed() {
            guard let signal = provider(value, texts: texts, fromLang: fromLang, toLang: toLang) else {
                continue
            }
            let next = result
            result = signal
            |> mapToSignal { value -> Signal<[AnyHashable: String]?, NoError> in
                if let value {
                    return .single(value)
                }
                return next
            }
        }
        return result
    }

    static func translate(texts: [AnyHashable: String], fromLang: String?, toLang: String) -> Signal<[AnyHashable: String]?, NoError> {
        var values: [Int32] = [engine]
        if fallback != engine && (fallback == google || fallback == apple) {
            values.append(fallback)
        }
        return chain(values, texts: texts, fromLang: fromLang, toLang: toLang)
    }

    static func translateWithFallback(texts: [AnyHashable: String], fromLang: String?, toLang: String) -> Signal<[AnyHashable: String]?, NoError> {
        return chain([fallback], texts: texts, fromLang: fromLang, toLang: toLang)
    }
}
