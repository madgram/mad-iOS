import Foundation
import UIKit
import ItemListUI
import TelegramUIPreferences

struct MadSettingsGroupInfo {
    let category: MadSettingsCategory
    let key: Int32
    let slug: String?
    let icon: String
    let ru: String
    let uk: String
    let en: String

    func title(languageCode: String) -> String {
        switch languageCode {
        case "ru":
            return self.ru
        case "uk":
            return self.uk
        default:
            return self.en
        }
    }
}

let madSettingsGroups: [MadSettingsGroupInfo] = [
    MadSettingsGroupInfo(category: .interface, key: 4, slug: "design", icon: "paintbrush", ru: "Оформление", uk: "Оформлення", en: "Appearance"),
    MadSettingsGroupInfo(category: .interface, key: 2000, slug: "profile-header", icon: "person.crop.circle", ru: "Профили и шапки", uk: "Профілі та шапки", en: "Profiles and Headers"),
    MadSettingsGroupInfo(category: .interface, key: 3400, slug: "chat-list", icon: "list.bullet", ru: "Список чатов", uk: "Список чатів", en: "Chat List"),
    MadSettingsGroupInfo(category: .interface, key: 2100, slug: "camera", icon: "camera", ru: "Камера и кружки", uk: "Камера та кружечки", en: "Camera and Round Videos"),
    MadSettingsGroupInfo(category: .chats, key: 2200, slug: "chat-extras", icon: "bubble.left.and.bubble.right", ru: "Чаты и каналы", uk: "Чати та канали", en: "Chats and Channels"),
    MadSettingsGroupInfo(category: .chats, key: 3, slug: "spoilers", icon: "eye", ru: "Спойлеры", uk: "Спойлери", en: "Spoilers"),
    MadSettingsGroupInfo(category: .chats, key: 3500, slug: "gestures", icon: "hand.tap", ru: "Жесты", uk: "Жести", en: "Gestures"),
    MadSettingsGroupInfo(category: .chats, key: 3600, slug: "service-messages", icon: "text.bubble", ru: "Служебные сообщения", uk: "Службові повідомлення", en: "Service Messages"),
    MadSettingsGroupInfo(category: .chats, key: 2300, slug: "links", icon: "link", ru: "Ссылки", uk: "Посилання", en: "Links"),
    MadSettingsGroupInfo(category: .messages, key: 2, slug: "archive-and-filters", icon: "archivebox", ru: "Архив и фильтры", uk: "Архів і фільтри", en: "Archive and Filters"),
    MadSettingsGroupInfo(category: .messages, key: 2400, slug: "view-once", icon: "flame", ru: "Одноразовые и инлайн", uk: "Одноразові та інлайн", en: "View Once and Inline"),
    MadSettingsGroupInfo(category: .messages, key: 3700, slug: "translation", icon: "character.bubble", ru: "Перевод", uk: "Переклад", en: "Translation"),
    MadSettingsGroupInfo(category: .messages, key: 3800, slug: "transcription", icon: "waveform", ru: "Расшифровка", uk: "Розшифровка", en: "Transcription"),
    MadSettingsGroupInfo(category: .messages, key: 3900, slug: "sending", icon: "paperplane", ru: "Отправка", uk: "Надсилання", en: "Sending"),
    MadSettingsGroupInfo(category: .messages, key: 4000, slug: "voice-and-files", icon: "doc", ru: "Голосовые и файлы", uk: "Голосові та файли", en: "Voice and Files"),
    MadSettingsGroupInfo(category: .privacy, key: 1, slug: nil, icon: "theatermasks", ru: "Режим призрака", uk: "Режим привида", en: "Ghost Mode"),
    MadSettingsGroupInfo(category: .privacy, key: 2600, slug: "locks", icon: "lock", ru: "Пароли и блокировки", uk: "Паролі та блокування", en: "Passwords and Locks"),
    MadSettingsGroupInfo(category: .privacy, key: 3100, slug: "protection", icon: "shield", ru: "Защита", uk: "Захист", en: "Protection"),
    MadSettingsGroupInfo(category: .privacy, key: 3000, slug: nil, icon: "record.circle", ru: "Режим стримера", uk: "Режим стрімера", en: "Streamer Mode"),
    MadSettingsGroupInfo(category: .privacy, key: 2500, slug: "people", icon: "person.2", ru: "Люди", uk: "Люди", en: "People"),
    MadSettingsGroupInfo(category: .privacy, key: 3150, slug: "memory", icon: "clock.arrow.circlepath", ru: "Память клиента", uk: "Пам'ять клієнта", en: "What the App Remembers"),
    MadSettingsGroupInfo(category: .privacy, key: 3200, slug: nil, icon: "person.crop.circle.badge.questionmark", ru: "Как меня видят", uk: "Як мене бачать", en: "How Others See Me"),
    MadSettingsGroupInfo(category: .hiding, key: 3, slug: "ads", icon: "megaphone", ru: "Реклама", uk: "Реклама", en: "Ads"),
    MadSettingsGroupInfo(category: .hiding, key: 2800, slug: "clutter", icon: "eye.slash", ru: "Лишнее", uk: "Зайве", en: "Clutter"),
    MadSettingsGroupInfo(category: .hiding, key: 4100, slug: "input-buttons", icon: "keyboard", ru: "Кнопки у поля ввода", uk: "Кнопки біля поля введення", en: "Input Buttons"),
    MadSettingsGroupInfo(category: .hiding, key: 4200, slug: "paid", icon: "star", ru: "Платное", uk: "Платне", en: "Paid Features"),
    MadSettingsGroupInfo(category: .hiding, key: 2900, slug: "hidden-text", icon: "text.badge.minus", ru: "Текст и правила", uk: "Текст і правила", en: "Text and Rules"),
    MadSettingsGroupInfo(category: .other, key: 2650, slug: "proxy", icon: "network", ru: "Обход блокировок", uk: "Обхід блокувань", en: "Getting Around Blocks"),
    MadSettingsGroupInfo(category: .other, key: 5, slug: "modes", icon: "bolt", ru: "Режимы", uk: "Режими", en: "Modes"),
    MadSettingsGroupInfo(category: .other, key: 2700, slug: "backup", icon: "externaldrive", ru: "Резервная копия", uk: "Резервна копія", en: "Backup")
]

func madSettingsGroup(category: MadSettingsCategory, key: Int32) -> MadSettingsGroupInfo? {
    return madSettingsGroups.first(where: { $0.category == category && $0.key == key })
}

func madSettingsGroup(slug: String) -> MadSettingsGroupInfo? {
    let slug = slug.lowercased()
    return madSettingsGroups.first(where: { $0.slug == slug })
}

func madSettingsEnabledCount(_ enabled: Int, of total: Int, languageCode: String) -> String {
    switch languageCode {
    case "ru":
        return "\(enabled) из \(total) включено"
    case "uk":
        return "\(enabled) з \(total) увімкнено"
    default:
        return "\(enabled) of \(total) enabled"
    }
}

let madToggleKeyNames: [WritableKeyPath<InterfaceTuningSettings, Bool>: String] = [
    \InterfaceTuningSettings.chatsTabBadgeIncludesMuted: "chatsTabBadgeIncludesMuted",
    \InterfaceTuningSettings.cleanOpenedLinks: "cleanOpenedLinks",
    \InterfaceTuningSettings.cleanSentLinks: "cleanSentLinks",
    \InterfaceTuningSettings.cleanTranscriptionFillers: "cleanTranscriptionFillers",
    \InterfaceTuningSettings.collapseJoinMessages: "collapseJoinMessages",
    \InterfaceTuningSettings.disableTelegramAI: "disableTelegramAI",
    \InterfaceTuningSettings.disableTonWallet: "disableTonWallet",
    \InterfaceTuningSettings.forceViewOnceVoice: "forceViewOnceVoice",
    \InterfaceTuningSettings.freeTranscription: "freeTranscription",
    \InterfaceTuningSettings.hideAttachButton: "hideAttachButton",
    \InterfaceTuningSettings.hideAutoremoveButton: "hideAutoremoveButton",
    \InterfaceTuningSettings.hideBirthdays: "hideBirthdays",
    \InterfaceTuningSettings.hideBotMenuButton: "hideBotMenuButton",
    \InterfaceTuningSettings.hideCommandsButton: "hideCommandsButton",
    \InterfaceTuningSettings.hideForeignAgentLabels: "hideForeignAgentLabels",
    \InterfaceTuningSettings.hideGiftInputButton: "hideGiftInputButton",
    \InterfaceTuningSettings.hidePaidStuff: "hidePaidStuff",
    \InterfaceTuningSettings.hidePhoneEverywhere: "hidePhoneEverywhere",
    \InterfaceTuningSettings.hidePinnedMessageBar: "hidePinnedMessageBar",
    \InterfaceTuningSettings.hideProxySponsor: "hideProxySponsor",
    \InterfaceTuningSettings.hideScheduledButton: "hideScheduledButton",
    \InterfaceTuningSettings.hideServiceMessages: "hideServiceMessages",
    \InterfaceTuningSettings.hideSimilarChannels: "hideSimilarChannels",
    \InterfaceTuningSettings.hideStarRating: "hideStarRating",
    \InterfaceTuningSettings.hideStickerButton: "hideStickerButton",
    \InterfaceTuningSettings.hideVoiceRecordButton: "hideVoiceRecordButton",
    \InterfaceTuningSettings.ignorePartnerWallpapers: "ignorePartnerWallpapers",
    \InterfaceTuningSettings.leakGuard: "leakGuard",
    \InterfaceTuningSettings.longTextAsFile: "longTextAsFile",
    \InterfaceTuningSettings.newProfileScreen: "newProfileScreen",
    \InterfaceTuningSettings.noAutoplayNextVoice: "noAutoplayNextVoice",
    \InterfaceTuningSettings.openTextFilesInApp: "openTextFilesInApp",
    \InterfaceTuningSettings.rememberDeletedNames: "rememberDeletedNames",
    \InterfaceTuningSettings.rememberPeerChanges: "rememberPeerChanges",
    \InterfaceTuningSettings.renameFilesBeforeSending: "renameFilesBeforeSending",
    \InterfaceTuningSettings.richChatListPreviews: "richChatListPreviews",
    \InterfaceTuningSettings.roundVideoMuted: "roundVideoMuted",
    \InterfaceTuningSettings.roundVideoUltraWide: "roundVideoUltraWide",
    \InterfaceTuningSettings.sectionLockEnabled: "sectionLockEnabled",
    \InterfaceTuningSettings.sendInlineWithoutVia: "sendInlineWithoutVia",
    \InterfaceTuningSettings.showExactViewCounts: "showExactViewCounts",
    \InterfaceTuningSettings.showInvisibleChars: "showInvisibleChars",
    \InterfaceTuningSettings.showJoinDates: "showJoinDates",
    \InterfaceTuningSettings.showMediaInfoInViewer: "showMediaInfoInViewer",
    \InterfaceTuningSettings.showMiniAppDomain: "showMiniAppDomain",
    \InterfaceTuningSettings.showMutualContactInHeader: "showMutualContactInHeader",
    \InterfaceTuningSettings.showNameInsteadOfPhone: "showNameInsteadOfPhone",
    \InterfaceTuningSettings.showOnlineCountAlways: "showOnlineCountAlways",
    \InterfaceTuningSettings.showPlatformRestricted: "showPlatformRestricted",
    \InterfaceTuningSettings.spendLockEnabled: "spendLockEnabled",
    \InterfaceTuningSettings.staticAnimatedAvatars: "staticAnimatedAvatars",
    \InterfaceTuningSettings.uploadLiveActivity: "uploadLiveActivity",
    \InterfaceTuningSettings.webSocketCloudflare: "webSocketCloudflare",
    \InterfaceTuningSettings.webSocketConnection: "webSocketConnection",
]

func madActionKey(_ action: MadAction) -> String {
    switch action {
    case .hiddenRules:
        return "hiddenRules"
    case .localNames:
        return "localNames"
    case .lockedChats:
        return "lockedChats"
    case .localPassword:
        return "localPassword"
    case .presenceList:
        return "presenceList"
    case .profileAccounts:
        return "profileAccounts"
    case .cameraResolution:
        return "cameraResolution"
    case .cameraFrameRate:
        return "cameraFrameRate"
    case .roundQuality:
        return "roundVideoQuality"
    case .exportSettings:
        return "exportSettings"
    case .importSettings:
        return "importSettings"
    case .sessions:
        return "sessions"
    case .changelogChat:
        return "changelogChat"
    case .autolock:
        return "autolock"
    case .panicCode:
        return "panicCode"
    case .streamer:
        return "streamerMode"
    case .howSeeMe:
        return "howSeeMe"
    case .webSocketWorker:
        return "webSocketWorker"
    case .hiddenFolders:
        return "hiddenFolders"
    case let .choice(key):
        switch key {
        case .translationEngine:
            return "translationEngine"
        case .translationFallback:
            return "translationFallback"
        case .transcriptionLanguage:
            return "transcriptionLanguage"
        case .doubleTapIncoming:
            return "doubleTapIncoming"
        case .doubleTapOutgoing:
            return "doubleTapOutgoing"
        case .swipeLeft:
            return "swipeLeft"
        case .swipeRight:
            return "swipeRight"
        }
    }
}

final class MadSettingsEntryTag: ItemListItemTag {
    let key: String

    init(key: String) {
        self.key = key
    }

    func isEqual(to other: ItemListItemTag) -> Bool {
        if let other = other as? MadSettingsEntryTag {
            return self.key == other.key
        }
        return false
    }
}

func madSettingsSymbolIcon(_ name: String, color: UIColor) -> UIImage? {
    guard let symbol = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 20.0, weight: .regular))?.withTintColor(color, renderingMode: .alwaysOriginal) else {
        return nil
    }
    let side: CGFloat = 29.0
    let box: CGFloat = 25.0
    let scale = min(box / max(symbol.size.width, 1.0), box / max(symbol.size.height, 1.0), 1.0)
    let drawSize = CGSize(width: symbol.size.width * scale, height: symbol.size.height * scale)
    return UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { _ in
        symbol.draw(in: CGRect(x: (side - drawSize.width) / 2.0, y: (side - drawSize.height) / 2.0, width: drawSize.width, height: drawSize.height))
    }
}
