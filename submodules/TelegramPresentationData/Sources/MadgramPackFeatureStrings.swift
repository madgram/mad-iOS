import Foundation

public struct MadgramPackFeatureStrings {
    public let headerInfo: String
    public let spoilersInfo: String
    public let chatsInfo: String
    public let messagesInfo: String
    public let peopleInfo: String
    public let hidingInfo: String
    public let hidingTextInfo: String
    public let otherInfo: String
    public let notificationsPrivacyInfo: String
    public let notifyText: String
    public let notifyPoll: String
    public let notifyTodo: String
    public let notifyGame: String
    public let notifyInvoice: String
    public let quietSection: String
    public let pinsFromMutedChats: String
    public let pinsFromMutedChatsInfo: String
    public let mutedSenders: String
    public let quietInfo: String
    public let muteSender: String
    public let unmuteSender: String
    public let senderMuted: String
    public let senderUnmuted: String
    public let mutedPeersSection: String
    public let mutedPeersEmpty: String
    public let mutedPeersInfo: String
    public let unmute: String
    public let autolockImmediately: String
    public let autolock5Seconds: String
    public let locksSection: String
    public let sectionLock: String
    public let lockArchive: String
    public let lockSecretChats: String
    public let lockCalls: String
    public let lockSettings: String
    public let lockDeleteChats: String
    public let lockDeletedMessages: String
    public let autolock: String
    public let sectionLockInfo: String
    public let panicCode: String
    public let panicSet: String
    public let panicChange: String
    public let panicRemove: String
    public let panicAccountsSection: String
    public let panicInfo: String
    public let panicNeedsLock: String
    public let panicEnter: String
    public let panicRepeat: String
    public let panicMismatch: String
    public let panicDigits: (Int) -> String
    public let panicOn: String
    public let streamerMode: String
    public let streamerWhatSection: String
    public let streamerLockedChats: String
    public let streamerDeleted: String
    public let streamerChatPreviews: String
    public let streamerBanners: String
    public let streamerWholeScreen: String
    public let streamerWhenSection: String
    public let streamerRecording: String
    public let streamerAirPlay: String
    public let streamerHowSection: String
    public let streamerRecordingOnly: String
    public let streamerBlurAll: String
    public let streamerInfo: String
    public let streamerShortInfo: String
    public let protectionSection: String
    public let leakGuard: String
    public let leakTokens: String
    public let leakPasswords: String
    public let leakCards: String
    public let leakSeeds: String
    public let miniAppDomain: String
    public let protectionInfo: String
    public let leakTitle: String
    public let leakText: (String) -> String
    public let leakSend: String
    public let privacyPresence: String
    public let privacyPhoto: String
    public let privacyPhone: String
    public let privacyBio: String
    public let privacyBirthday: String
    public let privacyGifts: String
    public let privacyCalls: String
    public let privacyForwards: String
    public let privacyForPeer: String
    public let privacyForPeerSection: (String) -> String
    public let privacyForPeerInfo: String
    public let howSeeMe: String
    public let howSeeMeByPeer: String
    public let howSeeMeStranger: String
    public let howSeeMeContact: String
    public let howSeeMeSection: String
    public let howSeeMeAs: (String) -> String
    public let howSeeMeYes: String
    public let howSeeMeNo: String
    public let howSeeMeInfo: String
    public let howSeeMePreviewHint: String
    public let profileSection: String
    public let translationSection: String
    public let translationEngine: String
    public let translationFallback: String
    public let translatorTelegram: String
    public let translatorGoogle: String
    public let translationInfoStore: String
    public let translatorApple: String
    public let translatorNone: String
    public let translationInfo: String
    public let transcriptionSection: String
    public let transcriptionLanguage: String
    public let transcriptionLanguageSystem: String
    public let cleanFillers: String
    public let transcriptionInfo: String
    public let gesturesSection: String
    public let doubleTapIncoming: String
    public let doubleTapOutgoing: String
    public let swipeLeft: String
    public let swipeRight: String
    public let gestureReaction: String
    public let gestureReply: String
    public let gestureEdit: String
    public let gestureCopy: String
    public let gestureTranslate: String
    public let gestureFavorite: String
    public let gestureMenu: String
    public let gestureNothing: String
    public let gestureForward: String
    public let gesturesInfo: String
    public let savedToFavorites: String
    public let copyAsText: String
    public let copiedMessages: (Int) -> String
    public let selectAllFromAuthor: String
    public let serviceSection: String
    public let hideServiceMessages: String
    public let serviceJoins: String
    public let servicePins: String
    public let servicePhotos: String
    public let serviceOther: String
    public let collapseJoins: String
    public let serviceInfo: String
    public let serviceJoined: (Int) -> String
    public let serviceLeft: (Int) -> String
    public let ignorePartnerWallpapers: String
    public let ignorePartnerWallpapersInfo: String
    public let chatListSection: String
    public let richPreviews: String
    public let hiddenFolders: String
    public let chatListInfo: String
    public let hideFolderHere: String
    public let showHiddenFolders: (Int) -> String
    public let folderHidden: String
    public let hiddenFoldersEmpty: String
    public let showFolder: String
    public let inputSection: String
    public let hideAttachButton: String
    public let hideBotMenuButton: String
    public let hideCommandsButton: String
    public let hideAutoremoveButton: String
    public let hideScheduledButton: String
    public let hideStickerButton: String
    public let inputInfo: String
    public let paidSection: String
    public let hidePaidStuff: String
    public let paidPremiumBadges: String
    public let paidProfileGifts: String
    public let paidReactions: String
    public let paidSettingsRows: String
    public let paidPromos: String
    public let hideStarRating: String
    public let paidInfo: String
    public let voiceFilesSection: String
    public let noAutoplayNextVoice: String
    public let openTextFiles: String
    public let voiceFilesInfo: String
    public let sleepTimer: String
    public let sleepTimerOn: String
    public let sleepTimerMinutes: (Int) -> String
    public let sleepTimerTrackEnd: String
    public let sleepTimerOff: String
    public let extractAudio: String
    public let saveSticker: String
    public let sendingSection: String
    public let renameFiles: String
    public let longTextAsFileToggle: String
    public let sendingInfo: String
    public let renameFileTitle: String
    public let renameFileSubtitle: String
    public let longTextTitle: String
    public let longTextText: (Int) -> String
    public let longTextAsFile: String
    public let longTextAsMessages: String
    public let memorySection: String
    public let rememberDeletedNames: String
    public let rememberPeerChanges: String
    public let memoryInfo: String
    public let history: String
    public let historyName: String
    public let historyUsername: String
    public let historyPhoto: String
    public let historyBio: String
    public let historyEmpty: String
    public let historyInfo: String
    public let moreNotificationsSection: String
    public let notifyDeletedEdited: String
    public let notifyDeletions: String
    public let notifyEdits: String
    public let notifyKicked: String
    public let moreNotificationsInfo: String
    public let kickedFrom: (String) -> String
    public let deletedOne: (String, String) -> String
    public let deletedMany: (String, Int) -> String
    public let editedOne: (String, String, String) -> String

    public init(languageCode: String) {
        func t(_ ru: String, _ en: String) -> String {
            return languageCode == "ru" ? ru : en
        }

        self.headerInfo = t("Что показывать в шапке чата и как выглядят аватарки. Меняется только у тебя на экране.", "What the chat header shows and how avatars look. Changes only on your screen.")
        self.spoilersInfo = t("Спойлеры открываются сразу, без тапа. Галочками выбери, где именно.", "Spoilers open right away, no tap needed. Pick where with the checkboxes.")
        self.chatsInfo = t("Убирает встроенный ИИ и кошелёк Telegram, показывает даты вступления, подробности медиа и точные цифры просмотров.", "Removes Telegram's built-in AI and wallet, shows join dates, media details and exact view counts.")
        self.messagesInfo = t("Одноразовые голосовые и кружки и ответы инлайн-ботов без подписи «via».", "View-once voice and video messages and inline bot results without the «via» label.")
        self.peopleInfo = t("Аккаунты площадок видят только пользователи клиента. Локальные имена и слежка за онлайном хранятся только на этом телефоне.", "Only mad users see your linked accounts. Local names and online tracking stay on this phone.")
        self.hidingInfo = t("Скрытое не удаляется: кнопки и плашки просто не показываются у тебя.", "Nothing is deleted: the buttons and banners just aren't shown to you.")
        self.hidingTextInfo = t("Правила прячут сообщения по словам или регулярным выражениям. Галочками выбери, где они работают.", "Rules hide messages by words or regular expressions. Pick where they apply with the checkboxes.")
        self.otherInfo = t("Энергосбережение выключает анимации и автозапуск видео. Локальный премиум видишь только ты.", "Power saving turns off animations and video autoplay. Only you see local Premium.")
        self.notificationsPrivacyInfo = t("Имя закрытого паролем чата в уведомлении не видно, а когда превью выключено, вместо текста пишется только тип: «Фото», «Голосовое сообщение», «Стикер».", "A password-locked chat never shows its name in notifications, and with previews off only the type is shown: «Photo», «Voice message», «Sticker».")
        self.notifyText = t("Сообщение", "Message")
        self.notifyPoll = t("Опрос", "Poll")
        self.notifyTodo = t("Список задач", "Checklist")
        self.notifyGame = t("Игра", "Game")
        self.notifyInvoice = t("Счёт", "Invoice")
        self.quietSection = t("Тишина", "Quiet")
        self.pinsFromMutedChats = t("Закрепы из чатов без звука", "Pins from muted chats")
        self.pinsFromMutedChatsInfo = t("Telegram присылает «закрепил сообщение», даже если чат заглушён или лежит в архиве. Включи, если такие уведомления всё-таки нужны.", "Telegram sends «pinned a message» even when the chat is muted or archived. Turn this on if you still want those notifications.")
        self.mutedSenders = t("Люди без уведомлений", "Muted people")
        self.quietInfo = t("Уведомления приходят, пока клиент открыт или висит в фоне. Когда iOS его выгружает, уведомлений нет вообще.", "mad's notifications arrive while the client is open or running in the background. Once iOS unloads it, there are no notifications at all.")
        self.muteSender = t("Не уведомлять об этом человеке", "Mute this person")
        self.unmuteSender = t("Снова уведомлять об этом человеке", "Unmute this person")
        self.senderMuted = t("Сообщения этого человека в группах больше не присылают уведомлений.", "This person's messages in groups no longer send notifications.")
        self.senderUnmuted = t("Уведомления от этого человека снова включены.", "Notifications from this person are back on.")
        self.mutedPeersSection = t("Без уведомлений", "Muted")
        self.mutedPeersEmpty = t("Пока никого. Зажми сообщение человека в группе или открой его профиль → «Не уведомлять об этом человеке».", "Nobody yet. Long-press someone's message in a group or open their profile → «Mute this person».")
        self.mutedPeersInfo = t("Их сообщения видны, но не присылают уведомлений, ни в одной группе. Скрытые отправители выше и так молчат.", "Their messages stay visible but never send notifications in any group. Hidden senders above are silent anyway.")
        self.unmute = t("Уведомлять", "Unmute")
        self.autolockImmediately = t("Сразу", "Immediately")
        self.autolock5Seconds = t("Через 5 секунд", "If away for 5 seconds")
        self.locksSection = t("Пароли и замки", "Passwords and locks")
        self.sectionLock = t("Закрыть паролем", "Lock with password")
        self.lockArchive = t("Архив", "Archive")
        self.lockSecretChats = t("Секретные чаты", "Secret chats")
        self.lockCalls = t("Звонки", "Calls")
        self.lockSettings = t("Настройки", "Settings")
        self.lockDeleteChats = t("Удаление и очистка чатов", "Deleting and clearing chats")
        self.lockDeletedMessages = t("Удалённые и изменённые сообщения", "Deleted and edited messages")
        self.autolock = t("Автоблокировка клиента", "App auto-lock")
        self.panicCode = t("Код паники", "Panic code")
        self.panicSet = t("Задать код паники", "Set panic code")
        self.panicChange = t("Сменить код паники", "Change panic code")
        self.panicRemove = t("Убрать код паники", "Remove panic code")
        self.panicAccountsSection = t("Из каких аккаунтов выйти", "Log out of these accounts")
        self.panicInfo = t("Если заставят открыть клиент, введи этот код вместо настоящего. Клиент откроется как обычно и сразу выйдет из отмеченных аккаунтов. Переписка останется на сервере, потом войдёшь по коду из SMS. Код должен быть того же вида и длины, что и твой код-пароль, иначе его заметят.", "If someone forces you to open the app, enter this code instead of the real one. The app opens as usual and logs out of the checked accounts right away. Your chats stay on the server, and you can sign back in with the SMS code later. The code must look like your real passcode and have the same length, or it will be noticed.")
        self.panicNeedsLock = t("Сначала поставь код-пароль (Конфиденциальность → Код-пароль) или локальный пароль клиента.", "Set a passcode (Privacy → Passcode) or a local app password first.")
        self.panicEnter = t("Код паники", "Panic code")
        self.panicRepeat = t("Ещё раз", "Repeat")
        self.panicMismatch = t("Коды не совпадают.", "The codes don't match.")
        self.panicDigits = { count in
            return t("Нужно столько же цифр, сколько в твоём код-пароле: \(count).", "Use as many digits as your passcode has: \(count).")
        }
        self.panicOn = t("Вкл", "On")
        self.streamerMode = t("Режим стримера", "Streamer mode")
        self.streamerWhatSection = t("Что прятать", "What to hide")
        self.streamerLockedChats = t("Заблокированные чаты", "Locked chats")
        self.streamerDeleted = t("Удалённые сообщения", "Deleted messages")
        self.streamerChatPreviews = t("Текст в списке чатов", "Chat list previews")
        self.streamerBanners = t("Уведомления внутри клиента", "In-app notifications")
        self.streamerWholeScreen = t("Весь экран", "Whole screen")
        self.streamerWhenSection = t("Когда", "When")
        self.streamerRecording = t("Запись и трансляция экрана", "Screen recording and broadcast")
        self.streamerAirPlay = t("AirPlay и второй экран", "AirPlay and external display")
        self.streamerHowSection = t("Как", "How")
        self.streamerRecordingOnly = t("Только в записи", "Only in the recording")
        self.streamerBlurAll = t("Размытие всего экрана", "Blur the whole screen")
        self.streamerInfo = t("Клиент сам замечает, что экран пишется, транслируется или показывается на телевизоре. «Только в записи»: у тебя всё видно как обычно, а в записи и на трансляции вместо отмеченного чёрный прямоугольник. «Размытие всего экрана» прячет и у тебя тоже. Удалённые сообщения и уведомления внутри клиента на это время просто пропадают.", "The app notices when the screen is being recorded, broadcast or shown on a TV. «Only in the recording»: you see everything as usual, while the recording or broadcast shows a black box instead of what's checked. «Blur the whole screen» hides it from you too. Deleted messages and in-app notifications simply disappear for that time.")
        self.protectionSection = t("Защита от ошибок", "Mistake protection")
        self.leakGuard = t("Проверять перед отправкой", "Check before sending")
        self.leakTokens = t("Ключи и токены", "Keys and tokens")
        self.leakPasswords = t("Пароли", "Passwords")
        self.leakCards = t("Номера карт", "Card numbers")
        self.leakSeeds = t("Фразы от криптокошельков", "Crypto wallet phrases")
        self.miniAppDomain = t("Адрес сайта в мини-приложениях", "Site address in mini apps")
        self.protectionInfo = t("Если в сообщении похоже на пароль, ключ или номер карты, клиент переспросит, точно ли отправить. Ничего никуда не отправляется, проверка идёт на телефоне. В шапке мини-приложения виден настоящий адрес сайта, так проще заметить подделку.", "If a message looks like it contains a password, key or card number, the app asks whether to send it. Nothing leaves the phone, the check runs locally. Mini apps show the real site address in their header, so a fake is easier to spot.")
        self.leakTitle = t("Похоже на секрет", "Looks like a secret")
        self.leakText = { kinds in
            return t("В сообщении есть что-то похожее на: \(kinds). Точно отправить?", "The message seems to contain: \(kinds). Send it anyway?")
        }
        self.leakSend = t("Отправить", "Send")
        self.privacyPresence = t("Когда я в сети", "When I'm online")
        self.privacyPhoto = t("Фото профиля", "Profile photo")
        self.privacyPhone = t("Номер телефона", "Phone number")
        self.privacyBio = t("О себе", "Bio")
        self.privacyBirthday = t("День рождения", "Birthday")
        self.privacyGifts = t("Подарки в профиле", "Gifts in profile")
        self.privacyCalls = t("Звонки мне", "Calling me")
        self.privacyForwards = t("Ссылка на меня в пересылках", "Link to me in forwards")
        self.privacyForPeer = t("Приватность для этого человека", "Privacy for this person")
        self.privacyForPeerSection = { name in
            return t("Что можно \(name)", "What \(name) can see")
        }
        self.privacyForPeerInfo = t("Здесь человек добавляется в исключения настроек приватности: «всегда разрешать» или «никогда не разрешать». Остальные исключения не трогаются.", "This adds the person to your privacy exceptions: «always allow» or «never allow». Other exceptions stay as they are.")
        self.howSeeMe = t("Как меня видят", "How others see me")
        self.howSeeMeByPeer = t("Как меня видит этот человек", "How this person sees me")
        self.howSeeMeStranger = t("Незнакомец", "Stranger")
        self.howSeeMeContact = t("Контакт", "Contact")
        self.howSeeMeSection = t("Что видно", "What's visible")
        self.howSeeMeAs = { name in
            return t("Глазами: \(name)", "As \(name)")
        }
        self.howSeeMeYes = t("да", "yes")
        self.howSeeMeNo = t("нет", "no")
        self.howSeeMeInfo = t("Открывает твой профиль так, как его видит незнакомец или контакт: что им не видно по твоей приватности, спрятано. Глазами конкретного человека: открой его профиль → ⋯ → «Как меня видит этот человек». Исключения по группам здесь не учитываются, так что это примерно.", "Opens your profile the way a stranger or a contact sees it: whatever your privacy hides from them is hidden. To see it as a specific person, open their profile → ⋯ → «How this person sees me». Group exceptions aren't counted, so it's an approximation.")
        self.howSeeMePreviewHint = t("Всё, что этому человеку не видно, спрятано", "Everything this person can't see is hidden")
        self.profileSection = t("Профиль", "Profile")
        self.translationSection = t("Перевод", "Translation")
        self.translationEngine = t("Переводчик", "Translator")
        self.translationFallback = t("Если не получилось", "If it fails")
        self.translatorTelegram = t("Telegram", "Telegram")
        self.translatorGoogle = t("Google", "Google")
        self.translationInfoStore = t("Telegram переводит без ограничений только с Premium. Apple переводит прямо на телефоне, без интернета, и текст никуда не уходит. Работает с iOS 18, язык нужно один раз скачать в настройках iPhone. Если выбранный переводчик не справился, клиент сам попробует запасной.", "Telegram translates without limits only with Premium. Apple translates right on the phone, offline, and the text never leaves it. Needs iOS 18, and the language has to be downloaded once in iPhone settings. If the chosen translator fails, the app tries the backup one.")
        self.translatorApple = t("Apple на телефоне", "Apple on device")
        self.translatorNone = t("Ничего не делать", "Do nothing")
        self.translationInfo = t("Telegram переводит без ограничений только с Premium. Google бесплатный, но текст, который ты переводишь, уходит в Google. Apple переводит прямо на телефоне, без интернета, и текст никуда не уходит. Работает с iOS 18, язык нужно один раз скачать в настройках iPhone. Если выбранный переводчик не справился, клиент сам попробует запасной.", "Telegram translates without limits only with Premium. Google is free, but the text you translate is sent to Google. Apple translates right on the phone, offline, and the text never leaves it. Needs iOS 18, and the language has to be downloaded once in iPhone settings. If the chosen translator fails, the app tries the backup one.")
        self.gesturesSection = t("Жесты", "Gestures")
        self.doubleTapIncoming = t("Двойной тап по чужому", "Double tap on others' messages")
        self.doubleTapOutgoing = t("Двойной тап по своему", "Double tap on my messages")
        self.swipeLeft = t("Свайп влево", "Swipe left")
        self.swipeRight = t("Свайп вправо", "Swipe right")
        self.gestureReaction = t("Реакция", "Reaction")
        self.gestureReply = t("Ответить", "Reply")
        self.gestureEdit = t("Изменить", "Edit")
        self.gestureCopy = t("Скопировать", "Copy")
        self.gestureTranslate = t("Перевести", "Translate")
        self.gestureFavorite = t("В Избранное", "To Saved Messages")
        self.gestureMenu = t("Меню", "Menu")
        self.gestureNothing = t("Ничего", "Nothing")
        self.gestureForward = t("Переслать", "Forward")
        self.gesturesInfo = t("Что происходит, когда дважды тапаешь или смахиваешь сообщение. Свайп вправо начинай с середины экрана: от левого края он по-прежнему возвращает назад.", "What happens when you double-tap or swipe a message. Start a right swipe from the middle of the screen: from the left edge it still goes back.")
        self.copyAsText = t("Скопировать текстом", "Copy as text")
        self.copiedMessages = { count in
            return t("Скопировано сообщений: \(count)", "Messages copied: \(count)")
        }
        self.selectAllFromAuthor = t("Выделить все сообщения автора", "Select all from this author")
        self.serviceSection = t("Служебные сообщения", "Service messages")
        self.hideServiceMessages = t("Прятать служебные сообщения", "Hide service messages")
        self.serviceJoins = t("Вступил и вышел", "Joined and left")
        self.servicePins = t("Закрепил сообщение", "Pinned a message")
        self.servicePhotos = t("Сменил фото или название", "Changed photo or title")
        self.serviceOther = t("Остальное", "Everything else")
        self.collapseJoins = t("Сворачивать вступления в одну строку", "Collapse joins into one line")
        self.serviceInfo = t("Служебные — это серые строчки вроде «Аня вступила в группу». Несколько вступлений и выходов подряд превращаются в одну строку «+12 вступили, 3 вышли», по тапу она раскрывается. Звонки, платежи и подарки не прячутся никогда.", "Service messages are the grey lines like «Anna joined the group». Several joins and leaves in a row become one line «12 joined, 3 left», tap it to expand. Calls, payments and gifts are never hidden.")
        self.serviceJoined = { count in
            return t("+\(count) вступили", "\(count) joined")
        }
        self.serviceLeft = { count in
            return t("\(count) вышли", "\(count) left")
        }
        self.ignorePartnerWallpapers = t("Не ставить чужие обои и темы", "Ignore others' wallpapers and themes")
        self.ignorePartnerWallpapersInfo = t("Обои и темы, которые собеседник поставил «для обоих», у тебя не появятся. Свои обои остаются.", "Wallpapers and themes the other person set «for both» won't show up for you. Your own wallpapers stay.")
        self.chatListSection = t("Список чатов", "Chat list")
        self.richPreviews = t("Жирный и моно в превью чатов", "Bold and mono in chat previews")
        self.hiddenFolders = t("Скрытые папки", "Hidden folders")
        self.chatListInfo = t("Превью последнего сообщения показывает жирный и моноширинный текст, как в самом чате. Чтобы спрятать папку только на этом телефоне, зажми её вкладку над списком чатов → «Скрыть на этом телефоне». На компьютере, других телефонах и на сервере она останется.", "The last message preview shows bold and monospace text like the chat does. To hide a folder on this phone only, long-press its tab above the chat list → «Hide on this phone». It stays on your computer, other phones and the server.")
        self.hideFolderHere = t("Скрыть на этом телефоне", "Hide on this phone")
        self.showHiddenFolders = { count in
            return t("Показать скрытые папки (\(count))", "Show hidden folders (\(count))")
        }
        self.folderHidden = t("Папка скрыта на этом телефоне", "Folder hidden on this phone")
        self.hiddenFoldersEmpty = t("Пока ничего не скрыто.", "Nothing is hidden yet.")
        self.showFolder = t("Показать", "Show")
        self.inputSection = t("Поле ввода", "Message field")
        self.hideAttachButton = t("Скрыть скрепку", "Hide the attach button")
        self.hideBotMenuButton = t("Скрыть кнопку меню бота", "Hide the bot menu button")
        self.hideCommandsButton = t("Скрыть кнопку команд", "Hide the commands button")
        self.hideAutoremoveButton = t("Скрыть таймер автоудаления", "Hide the auto-delete timer")
        self.hideScheduledButton = t("Скрыть кнопку отложенных", "Hide the scheduled button")
        self.hideStickerButton = t("Скрыть кнопку стикеров и эмодзи", "Hide the stickers and emoji button")
        self.inputInfo = t("Кнопки пропадают только у тебя. Без скрепки фото и файлы можно вставить из буфера, без кнопки стикеров их не открыть: верни её, когда понадобятся.", "The buttons disappear only for you. Without the attach button you can still paste photos and files, but without the stickers button there's no way to open them: turn it back on when needed.")
        self.paidSection = t("Платное и премиум", "Paid stuff and Premium")
        self.hidePaidStuff = t("Убрать платную мишуру", "Remove paid clutter")
        self.paidPremiumBadges = t("Звёздочки премиума у имён", "Premium stars next to names")
        self.paidProfileGifts = t("Подарки вокруг аватарки", "Gifts around the avatar")
        self.paidReactions = t("Платные реакции", "Paid reactions")
        self.paidSettingsRows = t("Премиум, звёзды и подарки в настройках", "Premium, Stars and gifts in settings")
        self.paidPromos = t("Реклама премиума в списке чатов", "Premium ads in the chat list")
        self.hideStarRating = t("Скрыть рейтинг в профиле", "Hide the rating in profiles")
        self.paidInfo = t("Убирает то, что Telegram продаёт. Галочки «проверен», «скам» и «фейк» остаются всегда: они защищают от обмана.", "Removes what Telegram sells. The «verified», «scam» and «fake» marks always stay: they protect you from fraud.")
        self.voiceFilesSection = t("Голосовые и файлы", "Voice messages and files")
        self.noAutoplayNextVoice = t("Не включать следующее голосовое", "Don't autoplay the next voice message")
        self.openTextFiles = t("Открывать текст и код в клиенте", "Open text and code in the app")
        self.voiceFilesInfo = t("Обычно после одного голосового сразу играет следующее. Таймер сна — в меню скорости плеера. Файлы .txt, .log, .json и код открываются с подсветкой прямо в клиенте. Звук из голосового, кружка или видео и стикер можно сохранить через меню сообщения.", "Normally the next voice message starts right after one ends. The sleep timer is in the player's speed menu. .txt, .log, .json and code files open with highlighting right in the app. You can save the sound of a voice message, round video or video, and stickers, from the message menu.")
        self.sleepTimer = t("Таймер сна", "Sleep timer")
        self.sleepTimerOn = t("включён", "on")
        self.sleepTimerMinutes = { minutes in
            return t("Через \(minutes) мин", "In \(minutes) min")
        }
        self.sleepTimerTrackEnd = t("В конце трека", "At the end of the track")
        self.sleepTimerOff = t("Выключить таймер", "Turn off the timer")
        self.extractAudio = t("Вытащить звук", "Extract audio")
        self.saveSticker = t("Сохранить стикер", "Save sticker")
        self.sendingSection = t("Отправка", "Sending")
        self.renameFiles = t("Предлагать переименовать файл", "Offer to rename files")
        self.longTextAsFileToggle = t("Длинный текст отправлять файлом", "Send long text as a file")
        self.sendingInfo = t("Перед отправкой файла (из «Файлов», фото или видео «как файл», несколько сразу) клиент предложит поменять имя: уйдёт «договор.pdf», а не «IMG_4821 (1).pdf». Отмена оставит имя как есть. Длинный текст можно отправить одним файлом .txt, а не пятью сообщениями подряд.", "Before sending a file (from Files, a photo or video «as a file», several at once) the app offers to rename it: «contract.pdf» instead of «IMG_4821 (1).pdf». Cancel keeps the name. Long text can go as one .txt file instead of five messages in a row.")
        self.renameFileTitle = t("Имя файла", "File name")
        self.renameFileSubtitle = t("Так файл увидит получатель.", "This is the name the recipient will see.")
        self.longTextTitle = t("Длинный текст", "Long text")
        self.longTextText = { count in
            return t("Текст не влезает в одно сообщение и уйдёт частями: \(count). Отправить его одним файлом .txt?", "The text doesn't fit into one message and will be split into \(count) parts. Send it as one .txt file?")
        }
        self.longTextAsFile = t("Одним файлом", "As one file")
        self.longTextAsMessages = t("Частями", "In parts")
        self.memorySection = t("Память о людях", "Remembering people")
        self.rememberDeletedNames = t("Помнить имена удалённых аккаунтов", "Remember names of deleted accounts")
        self.rememberPeerChanges = t("Запоминать смены имён и аватарок", "Remember name and photo changes")
        self.memoryInfo = t("Вместо «Удалённый аккаунт» видно, кто это был. История имён, юзернеймов, аватарок и описаний открывается в профиле: ⋯ → «История». Запоминается только то, что твой клиент сам видел. Всё хранится на этом телефоне.", "Instead of «Deleted Account» you see who it was. The history of names, usernames, photos and bios opens in the profile: ⋯ → «History». Only what your app has seen itself is remembered. Everything stays on this phone.")
        self.history = t("История", "History")
        self.historyName = t("Имя", "Name")
        self.historyUsername = t("Юзернейм", "Username")
        self.historyPhoto = t("Сменил фото", "Changed photo")
        self.historyBio = t("О себе", "Bio")
        self.historyEmpty = t("Клиент ещё не видел смен.", "The app hasn't seen any changes yet.")
        self.historyInfo = t("Здесь прошлые имена, юзернеймы и описания, которые этот клиент сам видел, с датой, когда заметил смену.", "Previous names, usernames and bios this app has seen itself, with the date it noticed the change.")
        self.moreNotificationsSection = t("Ещё уведомления", "More notifications")
        self.notifyDeletedEdited = t("Удалили или изменили сообщение", "A message was deleted or edited")
        self.notifyDeletions = t("Удаления", "Deletions")
        self.notifyEdits = t("Изменения", "Edits")
        self.notifyKicked = t("Меня удалили из группы или канала", "I was removed from a group or channel")
        self.moreNotificationsInfo = t("Клиент сообщит, если кто-то стёр или поправил сообщение у тебя в чатах, и покажет, что было. Удаление с другого твоего устройства тоже попадёт сюда.", "The app tells you when someone deletes or edits a message in your chats and shows what it said. Deleting from your other device counts too.")
        self.kickedFrom = { title in
            return t("Тебя удалили из «\(title)»", "You were removed from «\(title)»")
        }
        self.deletedOne = { author, text in
            return t("\(author) удалил сообщение: \(text)", "\(author) deleted a message: \(text)")
        }
        self.deletedMany = { author, count in
            return t("\(author) удалил сообщений: \(count)", "\(author) deleted \(count) messages")
        }
        self.editedOne = { author, oldText, newText in
            return t("\(author) изменил сообщение\nБыло: \(oldText)\nСтало: \(newText)", "\(author) edited a message\nWas: \(oldText)\nNow: \(newText)")
        }
        self.savedToFavorites = t("Сохранено в Избранное", "Saved to Saved Messages")
        self.transcriptionSection = t("Расшифровка голосовых", "Voice transcription")
        self.transcriptionLanguage = t("Язык голосовых", "Voice language")
        self.transcriptionLanguageSystem = t("Как на телефоне", "Same as phone")
        self.cleanFillers = t("Убирать «эээ» и «ну»", "Remove «uh» and «um»")
        self.transcriptionInfo = t("Голосовые расшифровываются прямо на телефоне. Если друг пишет на другом языке, выбери его здесь, иначе получится каша. Слова-паразиты убираются только из текста, звук не меняется.", "Voice messages are transcribed right on the phone. If a friend speaks another language, pick it here, or the text comes out garbled. Filler words are removed from the text only, the audio stays the same.")
        self.streamerShortInfo = t("Прячет переписку, когда экран пишется или показывается на телевизоре.", "Hides your chats while the screen is recorded or shown on a TV.")
        self.sectionLockInfo = t("«Закрыть паролем» спрашивает пароль клиента перед открытием отмеченного. После разблокировки он не спрашивается, пока не свернёшь клиент. Удалённые сообщения под замком не видны и в самих чатах. В автоблокировке клиента есть «Сразу»: клиент запирается, как только уходит в фон, а шторка и пункт управления его не запирают.", "«Lock with password» asks for mad's password before opening what's checked. Once unlocked it won't ask again until you leave the app. Locked deleted messages are hidden in chats too. App auto-lock has «Immediately»: the app locks as soon as it goes to the background, while Control Center and the notification shade don't lock it.")
    }
}
