import Foundation
import TelegramPresentationData
import TelegramUIPreferences
import TelegramCore

enum MadChoiceKey: Equatable {
    case translationEngine
    case translationFallback
    case transcriptionLanguage
    case doubleTapIncoming
    case doubleTapOutgoing
    case swipeLeft
    case swipeRight
}

struct MadChoiceOption {
    let title: String
    let value: Int32
}

func madChoiceKeyPath(_ key: MadChoiceKey) -> WritableKeyPath<InterfaceTuningSettings, Int32> {
    switch key {
    case .translationEngine:
        return \.translationEngine
    case .translationFallback:
        return \.translationFallback
    case .transcriptionLanguage:
        return \.transcriptionLanguage
    case .doubleTapIncoming:
        return \.doubleTapIncoming
    case .doubleTapOutgoing:
        return \.doubleTapOutgoing
    case .swipeLeft:
        return \.swipeLeft
    case .swipeRight:
        return \.swipeRight
    }
}

func madChoiceTitle(_ key: MadChoiceKey, pack: MadgramPackFeatureStrings) -> String {
    switch key {
    case .translationEngine:
        return pack.translationEngine
    case .translationFallback:
        return pack.translationFallback
    case .transcriptionLanguage:
        return pack.transcriptionLanguage
    case .doubleTapIncoming:
        return pack.doubleTapIncoming
    case .doubleTapOutgoing:
        return pack.doubleTapOutgoing
    case .swipeLeft:
        return pack.swipeLeft
    case .swipeRight:
        return pack.swipeRight
    }
}

func madChoiceOptions(_ key: MadChoiceKey, pack: MadgramPackFeatureStrings) -> [MadChoiceOption] {
    switch key {
    case .translationEngine:
        return [MadChoiceOption(title: pack.translatorTelegram, value: 0), MadChoiceOption(title: pack.translatorGoogle, value: 1), MadChoiceOption(title: pack.translatorApple, value: 2)].filter { !MadBuildFlavor.isAppStore || $0.value != 1 }
    case .translationFallback:
        return [MadChoiceOption(title: pack.translatorNone, value: 0), MadChoiceOption(title: pack.translatorGoogle, value: 1), MadChoiceOption(title: pack.translatorApple, value: 2), MadChoiceOption(title: pack.translatorTelegram, value: 3)].filter { !MadBuildFlavor.isAppStore || $0.value != 1 }
    case .transcriptionLanguage:
        return MadTranscriptionLanguages.all.enumerated().map { index, item in
            return MadChoiceOption(title: item.code.isEmpty ? pack.transcriptionLanguageSystem : item.title, value: Int32(index))
        }
    case .doubleTapIncoming, .doubleTapOutgoing:
        var options = [MadChoiceOption(title: pack.gestureReaction, value: 0), MadChoiceOption(title: pack.gestureReply, value: 1)]
        if key == .doubleTapOutgoing {
            options.append(MadChoiceOption(title: pack.gestureEdit, value: 7))
        }
        options += [MadChoiceOption(title: pack.gestureCopy, value: 2), MadChoiceOption(title: pack.gestureTranslate, value: 3), MadChoiceOption(title: pack.gestureFavorite, value: 4), MadChoiceOption(title: pack.gestureMenu, value: 5), MadChoiceOption(title: pack.gestureNothing, value: 6)]
        return options
    case .swipeLeft, .swipeRight:
        return [MadChoiceOption(title: pack.gestureReply, value: 1), MadChoiceOption(title: pack.gestureForward, value: 8), MadChoiceOption(title: pack.gestureTranslate, value: 3), MadChoiceOption(title: pack.gestureCopy, value: 2), MadChoiceOption(title: pack.gestureFavorite, value: 4), MadChoiceOption(title: pack.gestureNothing, value: 6)]
    }
}

func madChoiceLabel(_ key: MadChoiceKey, settings: InterfaceTuningSettings, pack: MadgramPackFeatureStrings) -> String {
    var value = settings[keyPath: madChoiceKeyPath(key)]
    if MadBuildFlavor.isAppStore && value == 1 {
        if key == .translationEngine {
            value = 0
        } else if key == .translationFallback {
            value = 2
        }
    }
    return madChoiceOptions(key, pack: pack).first(where: { $0.value == value })?.title ?? ""
}

func madApplyChoice(_ key: MadChoiceKey, value: Int32, to settings: inout InterfaceTuningSettings) {
    settings[keyPath: madChoiceKeyPath(key)] = value
    if key == .translationEngine {
        settings.freeTranslation = value != 0
    }
}
