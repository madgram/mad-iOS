import Foundation
import Display
import AccountContext
import TelegramPresentationData

func madPackSearchableItems(context: AccountContext) -> [SettingsSearchableItem] {
    let strings = context.sharedContext.currentPresentationData.with { $0 }.strings
    let local = strings.localFeatures
    let extras = local.extras
    let pack = local.more.pack
    let root = local.madgram.title
    var items: [SettingsSearchableItem] = []
    func push(_ id: String, _ title: String, _ breadcrumbs: [String], _ alternate: [String], _ controller: @escaping (AccountContext) -> ViewController) {
        items.append(SettingsSearchableItem(id: "mad/pack/" + id, title: title, alternate: alternate, icon: .madgram, breadcrumbs: breadcrumbs, present: { context, _, present in
            present(.push, controller(context))
        }))
    }
    func category(_ id: String, _ title: String, _ category: MadSettingsCategory, _ categoryTitle: String, _ alternate: [String]) {
        push(id, title, [root, categoryTitle], alternate, { madgramSettingsController(context: $0, category: category) })
    }
    category("section-lock", pack.sectionLock, .privacy, extras.categoryPrivacy, [pack.lockArchive, pack.lockSecretChats, pack.lockCalls, pack.lockDeleteChats, pack.lockDeletedMessages, "замок", "пароль", "lock"])
    category("leak-guard", pack.leakGuard, .privacy, extras.categoryPrivacy, [pack.protectionSection, pack.leakTokens, pack.leakPasswords, pack.leakCards, pack.leakSeeds, "токен", "ключ", "token", "api key", "сид"])
    category("mini-app-domain", pack.miniAppDomain, .privacy, extras.categoryPrivacy, ["мини-приложение", "мини-апп", "домен", "mini app", "domain"])
    category("gestures", pack.gesturesSection, .chats, extras.categoryChats, [pack.doubleTapIncoming, pack.doubleTapOutgoing, pack.swipeLeft, pack.swipeRight, "двойной тап", "свайп", "жест", "double tap", "swipe"])
    category("service-messages", pack.hideServiceMessages, .chats, extras.categoryChats, [pack.serviceSection, pack.collapseJoins, "вступил", "вышел", "служебные", "service messages"])
    category("partner-wallpapers", pack.ignorePartnerWallpapers, .chats, extras.categoryChats, ["обои", "тема", "wallpaper", "theme"])
    category("rich-previews", pack.richPreviews, .interface, extras.categoryInterface, [pack.chatListSection, "превью", "жирный", "моно", "preview"])
    push("hidden-folders", pack.hiddenFolders, [root, extras.categoryInterface], ["папка", "папки", "скрыть папку", "folders"], { madHiddenFoldersController(context: $0) })
    category("input-buttons", pack.inputSection, .hiding, local.more.categoryHiding, [pack.hideAttachButton, pack.hideBotMenuButton, pack.hideCommandsButton, pack.hideAutoremoveButton, pack.hideScheduledButton, pack.hideStickerButton, "скрепка", "кнопка", "поле ввода"])
    category("paid", pack.hidePaidStuff, .hiding, local.more.categoryHiding, [pack.paidSection, pack.paidPremiumBadges, pack.paidProfileGifts, pack.paidReactions, pack.hideStarRating, "премиум", "звёзды", "подарки", "рейтинг", "premium", "stars"])
    category("voice-files", pack.noAutoplayNextVoice, .messages, extras.categoryMessages, [pack.voiceFilesSection, pack.openTextFiles, pack.sleepTimer, "голосовое", "автоплей", "таймер сна", "код", "autoplay", "sleep timer"])
    category("sending", pack.longTextAsFileToggle, .messages, extras.categoryMessages, [pack.sendingSection, pack.renameFiles, "длинный текст", "файл", "переименовать", "rename"])
    category("translation", pack.translationEngine, .messages, extras.categoryMessages, [pack.translationSection, pack.translationFallback, "перевод", "переводчик", "Google", "Apple", "translate"])
    category("transcription-language", pack.transcriptionLanguage, .messages, extras.categoryMessages, [pack.transcriptionSection, pack.cleanFillers, "расшифровка", "язык", "transcription"])
    category("autolock", pack.autolock, .privacy, extras.categoryPrivacy, [pack.autolockImmediately, pack.autolock5Seconds, "автоблокировка", "auto-lock", "код-пароль"])
    push("panic", pack.panicCode, [root, extras.categoryPrivacy], ["паника", "фейковый пароль", "тревожный", "panic", "duress"], { madPanicController(context: $0) })
    push("streamer", pack.streamerMode, [root, extras.categoryPrivacy], ["стример", "запись экрана", "трансляция", "AirPlay", "streamer", "screen recording"], { madStreamerController(context: $0) })
    push("how-see-me", pack.howSeeMe, [root, extras.categoryPrivacy], ["как меня видят", "глазами", "предпросмотр профиля", "how others see me"], { madHowOthersSeeMeController(context: $0) })
    push("deleted-edited", pack.notifyDeletedEdited, [root, extras.categoryNotifications], [pack.moreNotificationsSection, pack.notifyKicked, "удалил", "изменил", "кикнули", "deleted", "edited", "kicked"], { notificationsAndSoundsController(context: $0, exceptionsList: nil) })
    category("people-memory", pack.rememberDeletedNames, .privacy, extras.categoryPrivacy, [pack.memorySection, pack.rememberPeerChanges, pack.history, "история имён", "удалённый аккаунт", "deleted account"])
    push("pins-muted", pack.pinsFromMutedChats, [root, extras.categoryNotifications], ["закреп", "закрепил", "pin", "pinned"], { notificationsAndSoundsController(context: $0, exceptionsList: nil) })
    push("muted-people", pack.mutedSenders, [root, local.messageFilter.title], ["мут", "заглушить", "без уведомлений", "mute"], { messageFilterSettingsController(context: $0) })
    return items
}
