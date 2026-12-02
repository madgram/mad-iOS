import Foundation
import SwiftSignalKit
import TelegramCore

public enum MadSubToggle: String, CaseIterable {
    case birthdaysChatList
    case birthdaysChat
    case birthdaysProfile
    case aiInput
    case aiSummaries
    case staticAvatarsChatList
    case staticAvatarsChats
    case staticAvatarsProfile
    case similarInChat
    case similarInProfile
    case similarBots
    case viewOnceVoice
    case viewOnceRounds
    case foreignAgentMessages
    case foreignAgentChatList
    case hiddenRulesChats
    case hiddenRulesChatList
    case hiddenRulesNotifications
    case phoneOthers
    case phoneMine
    case joinDateMine
    case joinDateMembers
    case spendReactions
    case spendMessages
    case spendGifts
    case spendTransfer
    case spendPayments
    case spoilersPrivate
    case spoilersGroups
    case spoilersChannels
    case spoilersSaved
    case spoilersProfileMedia
    case lockArchive
    case lockSecretChats
    case lockCalls
    case lockSettings
    case lockDeleteChats
    case lockDeletedMessages
    case streamerLockedChats
    case streamerDeleted
    case streamerChatPreviews
    case streamerBanners
    case streamerWholeScreen
    case streamerRecording
    case streamerAirPlay
    case leakTokens
    case leakPasswords
    case leakCards
    case leakSeeds
    case serviceJoins
    case servicePins
    case servicePhotos
    case serviceOther
    case paidPremiumBadges
    case paidProfileGifts
    case paidReactions
    case paidSettingsRows
    case paidPromos
    case notifyDeletions
    case notifyEdits

    public var defaultValue: Bool {
        switch self {
        case .spoilersSaved, .streamerChatPreviews, .streamerWholeScreen:
            return false
        default:
            return true
        }
    }
}

public struct InterfaceTuningSettings: Codable, Equatable {
    public var concealBottomBar: Bool
    public var showContactsShortcut: Bool
    public var showCallsShortcut: Bool
    public var showTabLabels: Bool
    public var showSearchShortcut: Bool
    public var stretchBottomBar: Bool
    public var showAppBadge: Bool
    public var classicDesign: Bool

    public var showProfileIdentifiers: Bool
    public var showDataCenter: Bool
    public var showRegistrationDate: Bool
    public var showChatCreationDate: Bool

    public var showCallbackData: Bool
    public var notifyDeletedEdited: Bool
    public var notifyKicked: Bool
    public var rememberPeerChanges: Bool
    public var rememberDeletedNames: Bool
    public var longTextAsFile: Bool
    public var renameFilesBeforeSending: Bool
    public var openTextFilesInApp: Bool
    public var noAutoplayNextVoice: Bool
    public var hideStarRating: Bool
    public var hidePaidStuff: Bool
    public var hideStickerButton: Bool
    public var hideScheduledButton: Bool
    public var hideAutoremoveButton: Bool
    public var hideCommandsButton: Bool
    public var hideBotMenuButton: Bool
    public var hideAttachButton: Bool
    public var richChatListPreviews: Bool
    public var ignorePartnerWallpapers: Bool
    public var collapseJoinMessages: Bool
    public var hideServiceMessages: Bool
    public var swipeRight: Int32
    public var swipeLeft: Int32
    public var doubleTapOutgoing: Int32
    public var doubleTapIncoming: Int32
    public var cleanTranscriptionFillers: Bool
    public var transcriptionLanguage: Int32
    public var translationFallback: Int32
    public var translationEngine: Int32
    public var showMiniAppDomain: Bool
    public var leakGuard: Bool
    public var streamerBlur: Bool
    public var streamerMode: Bool
    public var sectionLockEnabled: Bool
    public var pinsFromMutedChats: Bool

    public var hideStoryStrip: Bool
    public var disableStoryCameraSwipe: Bool
    public var confirmStoryOpen: Bool
    public var allowStoryRepost: Bool

    public var startRoundVideoWithRearCamera: Bool
    public var hideGalleryCamera: Bool?
    public var hidePhoneInSettings: Bool
    public var hideBusinessBotPanel: Bool
    public var businessBotPanelVisibilityOverrides: [Int64: Bool]
    public var showOnlineInGroups: Bool
    public var showSecondsInMessages: Bool
    public var showSecondsInLastSeen: Bool
    public var showExactViewCounts: Bool
    public var showChatCompanion: Bool
    public var showAgentTab: Bool
    public var hideVoiceRecordButton: Bool
    public var hidePinnedMessageBar: Bool
    public var forceViewOnceVoice: Bool
    public var hideGiftInputButton: Bool
    public var hideSimilarChannels: Bool
    public var hideBirthdays: Bool
    public var disableTelegramAI: Bool
    public var disableTonWallet: Bool
    public var showOnlineCountAlways: Bool
    public var hideProxySponsor: Bool
    public var staticAnimatedAvatars: Bool
    public var sendInlineWithoutVia: Bool
    public var showNameInsteadOfPhone: Bool
    public var hidePhoneEverywhere: Bool
    public var showMutualContactInHeader: Bool
    public var showJoinDates: Bool
    public var showInvisibleChars: Bool
    public var cleanSentLinks: Bool
    public var cleanOpenedLinks: Bool
    public var hideForeignAgentLabels: Bool
    public var showMediaInfoInViewer: Bool
    public var freeTranslation: Bool
    public var freeTranscription: Bool
    public var roundVideoUltraWide: Bool
    public var spendLockEnabled: Bool
    public var subToggles: [String: Bool]
    public var cameraResolution: Int32
    public var cameraFrameRate: Int32
    public var roundVideoQuality: Int32
    public var uploadLiveActivity: Bool
    public var chatsTabBadgeIncludesMuted: Bool
    public var webSocketConnection: Bool
    public var webSocketCloudflare: Bool
    public var webSocketWorkerDomains: String
    public var webSocketCloudflareDomains: String
    public var showPlatformRestricted: Bool
    public var roundVideoMuted: Bool
    public var newProfileScreen: Bool
    public var hideNewsTab: Bool
    public var subscribeToChats: Bool

    public init(
        concealBottomBar: Bool,
        showContactsShortcut: Bool,
        showCallsShortcut: Bool,
        showTabLabels: Bool,
        showSearchShortcut: Bool,
        stretchBottomBar: Bool,
        showAppBadge: Bool = true,
        classicDesign: Bool = false,
        showProfileIdentifiers: Bool,
        showDataCenter: Bool,
        showRegistrationDate: Bool,
        showChatCreationDate: Bool,
        showCallbackData: Bool = false,
        notifyDeletedEdited: Bool = false,
        notifyKicked: Bool = true,
        rememberPeerChanges: Bool = false,
        rememberDeletedNames: Bool = true,
        longTextAsFile: Bool = true,
        renameFilesBeforeSending: Bool = true,
        openTextFilesInApp: Bool = true,
        noAutoplayNextVoice: Bool = false,
        hideStarRating: Bool = false,
        hidePaidStuff: Bool = false,
        hideStickerButton: Bool = false,
        hideScheduledButton: Bool = false,
        hideAutoremoveButton: Bool = false,
        hideCommandsButton: Bool = false,
        hideBotMenuButton: Bool = false,
        hideAttachButton: Bool = false,
        richChatListPreviews: Bool = true,
        ignorePartnerWallpapers: Bool = false,
        collapseJoinMessages: Bool = false,
        hideServiceMessages: Bool = false,
        swipeRight: Int32 = 6,
        swipeLeft: Int32 = 1,
        doubleTapOutgoing: Int32 = 0,
        doubleTapIncoming: Int32 = 0,
        cleanTranscriptionFillers: Bool = false,
        transcriptionLanguage: Int32 = 0,
        translationFallback: Int32 = 2,
        translationEngine: Int32 = 0,
        showMiniAppDomain: Bool = true,
        leakGuard: Bool = true,
        streamerBlur: Bool = false,
        streamerMode: Bool = false,
        sectionLockEnabled: Bool = false,
        pinsFromMutedChats: Bool = false,
        hideStoryStrip: Bool,
        disableStoryCameraSwipe: Bool,
        confirmStoryOpen: Bool,
        allowStoryRepost: Bool,
        startRoundVideoWithRearCamera: Bool,
        hideGalleryCamera: Bool?,
        hidePhoneInSettings: Bool,
        hideBusinessBotPanel: Bool = false,
        businessBotPanelVisibilityOverrides: [Int64: Bool] = [:],
        showOnlineInGroups: Bool = true,
        showSecondsInMessages: Bool = false,
        showSecondsInLastSeen: Bool = false,
        showExactViewCounts: Bool = false,
        showChatCompanion: Bool = false,
        showAgentTab: Bool = false,
        hideVoiceRecordButton: Bool = false,
        hidePinnedMessageBar: Bool = false,
        forceViewOnceVoice: Bool = false,
        hideGiftInputButton: Bool = false,
        hideSimilarChannels: Bool = false,
        hideBirthdays: Bool = false,
        disableTelegramAI: Bool = false,
        disableTonWallet: Bool = false,
        showOnlineCountAlways: Bool = false,
        hideProxySponsor: Bool = false,
        staticAnimatedAvatars: Bool = false,
        sendInlineWithoutVia: Bool = false,
        showNameInsteadOfPhone: Bool = false,
        hidePhoneEverywhere: Bool = false,
        showMutualContactInHeader: Bool = false,
        showJoinDates: Bool = false,
        showInvisibleChars: Bool = false,
        cleanSentLinks: Bool = false,
        cleanOpenedLinks: Bool = false,
        hideForeignAgentLabels: Bool = false,
        showMediaInfoInViewer: Bool = false,
        freeTranslation: Bool = false,
        freeTranscription: Bool = false,
        roundVideoUltraWide: Bool = false,
        spendLockEnabled: Bool = false,
        subToggles: [String: Bool] = [:],
        cameraResolution: Int32 = 1080,
        cameraFrameRate: Int32 = 30,
        roundVideoQuality: Int32 = 0,
        uploadLiveActivity: Bool = true,
        chatsTabBadgeIncludesMuted: Bool = false,
        webSocketConnection: Bool = false,
        webSocketCloudflare: Bool = true,
        webSocketWorkerDomains: String = "",
        webSocketCloudflareDomains: String = "",
        showPlatformRestricted: Bool = false,
        roundVideoMuted: Bool = false,
        newProfileScreen: Bool = false,
        hideNewsTab: Bool = false,
        subscribeToChats: Bool = false
    ) {
        self.concealBottomBar = concealBottomBar
        self.showContactsShortcut = showContactsShortcut
        self.showCallsShortcut = showCallsShortcut
        self.showTabLabels = showTabLabels
        self.showSearchShortcut = showSearchShortcut
        self.stretchBottomBar = stretchBottomBar
        self.showAppBadge = showAppBadge
        self.classicDesign = classicDesign
        self.showProfileIdentifiers = showProfileIdentifiers
        self.showDataCenter = showDataCenter
        self.showRegistrationDate = showRegistrationDate
        self.showChatCreationDate = showChatCreationDate
        self.showCallbackData = showCallbackData
        self.notifyDeletedEdited = notifyDeletedEdited
        self.notifyKicked = notifyKicked
        self.rememberPeerChanges = rememberPeerChanges
        self.rememberDeletedNames = rememberDeletedNames
        self.longTextAsFile = longTextAsFile
        self.renameFilesBeforeSending = renameFilesBeforeSending
        self.openTextFilesInApp = openTextFilesInApp
        self.noAutoplayNextVoice = noAutoplayNextVoice
        self.hideStarRating = hideStarRating
        self.hidePaidStuff = hidePaidStuff
        self.hideStickerButton = hideStickerButton
        self.hideScheduledButton = hideScheduledButton
        self.hideAutoremoveButton = hideAutoremoveButton
        self.hideCommandsButton = hideCommandsButton
        self.hideBotMenuButton = hideBotMenuButton
        self.hideAttachButton = hideAttachButton
        self.richChatListPreviews = richChatListPreviews
        self.ignorePartnerWallpapers = ignorePartnerWallpapers
        self.collapseJoinMessages = collapseJoinMessages
        self.hideServiceMessages = hideServiceMessages
        self.swipeRight = swipeRight
        self.swipeLeft = swipeLeft
        self.doubleTapOutgoing = doubleTapOutgoing
        self.doubleTapIncoming = doubleTapIncoming
        self.cleanTranscriptionFillers = cleanTranscriptionFillers
        self.transcriptionLanguage = transcriptionLanguage
        self.translationFallback = translationFallback
        self.translationEngine = translationEngine
        self.showMiniAppDomain = showMiniAppDomain
        self.leakGuard = leakGuard
        self.streamerBlur = streamerBlur
        self.streamerMode = streamerMode
        self.sectionLockEnabled = sectionLockEnabled
        self.pinsFromMutedChats = pinsFromMutedChats
        self.hideStoryStrip = hideStoryStrip
        self.disableStoryCameraSwipe = disableStoryCameraSwipe
        self.confirmStoryOpen = confirmStoryOpen
        self.allowStoryRepost = allowStoryRepost
        self.startRoundVideoWithRearCamera = startRoundVideoWithRearCamera
        self.hideGalleryCamera = hideGalleryCamera
        self.hidePhoneInSettings = hidePhoneInSettings
        self.hideBusinessBotPanel = hideBusinessBotPanel
        self.businessBotPanelVisibilityOverrides = businessBotPanelVisibilityOverrides
        self.showOnlineInGroups = showOnlineInGroups
        self.showSecondsInMessages = showSecondsInMessages
        self.showSecondsInLastSeen = showSecondsInLastSeen
        self.showExactViewCounts = showExactViewCounts
        self.showChatCompanion = showChatCompanion
        self.showAgentTab = showAgentTab
        self.hideVoiceRecordButton = hideVoiceRecordButton
        self.hidePinnedMessageBar = hidePinnedMessageBar
        self.forceViewOnceVoice = forceViewOnceVoice
        self.hideGiftInputButton = hideGiftInputButton
        self.hideSimilarChannels = hideSimilarChannels
        self.hideBirthdays = hideBirthdays
        self.disableTelegramAI = disableTelegramAI
        self.disableTonWallet = disableTonWallet
        self.showOnlineCountAlways = showOnlineCountAlways
        self.hideProxySponsor = hideProxySponsor
        self.staticAnimatedAvatars = staticAnimatedAvatars
        self.sendInlineWithoutVia = sendInlineWithoutVia
        self.showNameInsteadOfPhone = showNameInsteadOfPhone
        self.hidePhoneEverywhere = hidePhoneEverywhere
        self.showMutualContactInHeader = showMutualContactInHeader
        self.showJoinDates = showJoinDates
        self.showInvisibleChars = showInvisibleChars
        self.cleanSentLinks = cleanSentLinks
        self.cleanOpenedLinks = cleanOpenedLinks
        self.hideForeignAgentLabels = hideForeignAgentLabels
        self.showMediaInfoInViewer = showMediaInfoInViewer
        self.freeTranslation = freeTranslation
        self.freeTranscription = freeTranscription
        self.roundVideoUltraWide = roundVideoUltraWide
        self.spendLockEnabled = spendLockEnabled
        self.subToggles = subToggles
        self.cameraResolution = cameraResolution
        self.cameraFrameRate = cameraFrameRate
        self.roundVideoQuality = roundVideoQuality
        self.uploadLiveActivity = uploadLiveActivity
        self.chatsTabBadgeIncludesMuted = chatsTabBadgeIncludesMuted
        self.webSocketConnection = webSocketConnection
        self.webSocketCloudflare = webSocketCloudflare
        self.webSocketWorkerDomains = webSocketWorkerDomains
        self.webSocketCloudflareDomains = webSocketCloudflareDomains
        self.showPlatformRestricted = showPlatformRestricted
        self.roundVideoMuted = roundVideoMuted
        self.newProfileScreen = newProfileScreen
        self.hideNewsTab = hideNewsTab
        self.subscribeToChats = subscribeToChats
    }

    private enum CodingKeys: String, CodingKey {
        case concealBottomBar, showContactsShortcut, showCallsShortcut, showTabLabels, showSearchShortcut, stretchBottomBar
        case showAppBadge, classicDesign
        case showProfileIdentifiers, showDataCenter, showRegistrationDate, showChatCreationDate
        case showCallbackData
        case notifyDeletedEdited
        case notifyKicked
        case rememberPeerChanges
        case rememberDeletedNames
        case longTextAsFile
        case renameFilesBeforeSending
        case openTextFilesInApp
        case noAutoplayNextVoice
        case hideStarRating
        case hidePaidStuff
        case hideStickerButton
        case hideScheduledButton
        case hideAutoremoveButton
        case hideCommandsButton
        case hideBotMenuButton
        case hideAttachButton
        case richChatListPreviews
        case ignorePartnerWallpapers
        case collapseJoinMessages
        case hideServiceMessages
        case swipeRight
        case swipeLeft
        case doubleTapOutgoing
        case doubleTapIncoming
        case cleanTranscriptionFillers
        case transcriptionLanguage
        case translationFallback
        case translationEngine
        case showMiniAppDomain
        case leakGuard
        case streamerBlur
        case streamerMode
        case sectionLockEnabled
        case pinsFromMutedChats
        case hideStoryStrip, disableStoryCameraSwipe, confirmStoryOpen, allowStoryRepost
        case startRoundVideoWithRearCamera, hideGalleryCamera, hidePhoneInSettings
        case hideBusinessBotPanel, businessBotPanelVisibilityOverrides
        case showOnlineInGroups
        case showSecondsInMessages, showSecondsInLastSeen, showExactViewCounts
        case showChatCompanion
        case showAgentTab
        case hideVoiceRecordButton, hidePinnedMessageBar, forceViewOnceVoice, hideGiftInputButton, hideSimilarChannels, hideBirthdays, disableTelegramAI, disableTonWallet, showOnlineCountAlways, hideProxySponsor, staticAnimatedAvatars, sendInlineWithoutVia, showNameInsteadOfPhone, hidePhoneEverywhere, showMutualContactInHeader, showJoinDates, showInvisibleChars, cleanSentLinks, cleanOpenedLinks, hideForeignAgentLabels, showMediaInfoInViewer, freeTranslation, freeTranscription, roundVideoUltraWide, spendLockEnabled, subToggles, cameraResolution, cameraFrameRate, roundVideoQuality
        case uploadLiveActivity
        case chatsTabBadgeIncludesMuted
        case webSocketConnection
        case webSocketCloudflare
        case webSocketWorkerDomains
        case webSocketCloudflareDomains
        case showPlatformRestricted
        case roundVideoMuted
        case newProfileScreen
        case hideNewsTab
        case subscribeToChats
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.concealBottomBar = try container.decodeIfPresent(Bool.self, forKey: .concealBottomBar) ?? false
        self.showContactsShortcut = try container.decodeIfPresent(Bool.self, forKey: .showContactsShortcut) ?? true
        self.showCallsShortcut = try container.decodeIfPresent(Bool.self, forKey: .showCallsShortcut) ?? true
        self.showTabLabels = try container.decodeIfPresent(Bool.self, forKey: .showTabLabels) ?? true
        self.showSearchShortcut = try container.decodeIfPresent(Bool.self, forKey: .showSearchShortcut) ?? true
        self.stretchBottomBar = try container.decodeIfPresent(Bool.self, forKey: .stretchBottomBar) ?? false
        self.showAppBadge = try container.decodeIfPresent(Bool.self, forKey: .showAppBadge) ?? true
        self.classicDesign = try container.decodeIfPresent(Bool.self, forKey: .classicDesign) ?? false
        self.showProfileIdentifiers = try container.decodeIfPresent(Bool.self, forKey: .showProfileIdentifiers) ?? false
        self.showDataCenter = try container.decodeIfPresent(Bool.self, forKey: .showDataCenter) ?? false
        self.showRegistrationDate = try container.decodeIfPresent(Bool.self, forKey: .showRegistrationDate) ?? false
        self.showChatCreationDate = try container.decodeIfPresent(Bool.self, forKey: .showChatCreationDate) ?? false
        self.showCallbackData = try container.decodeIfPresent(Bool.self, forKey: .showCallbackData) ?? false
        self.notifyDeletedEdited = try container.decodeIfPresent(Bool.self, forKey: .notifyDeletedEdited) ?? false
        self.notifyKicked = try container.decodeIfPresent(Bool.self, forKey: .notifyKicked) ?? true
        self.rememberPeerChanges = try container.decodeIfPresent(Bool.self, forKey: .rememberPeerChanges) ?? false
        self.rememberDeletedNames = try container.decodeIfPresent(Bool.self, forKey: .rememberDeletedNames) ?? true
        self.longTextAsFile = try container.decodeIfPresent(Bool.self, forKey: .longTextAsFile) ?? true
        self.renameFilesBeforeSending = try container.decodeIfPresent(Bool.self, forKey: .renameFilesBeforeSending) ?? true
        self.openTextFilesInApp = try container.decodeIfPresent(Bool.self, forKey: .openTextFilesInApp) ?? true
        self.noAutoplayNextVoice = try container.decodeIfPresent(Bool.self, forKey: .noAutoplayNextVoice) ?? false
        self.hideStarRating = try container.decodeIfPresent(Bool.self, forKey: .hideStarRating) ?? false
        self.hidePaidStuff = try container.decodeIfPresent(Bool.self, forKey: .hidePaidStuff) ?? false
        self.hideStickerButton = try container.decodeIfPresent(Bool.self, forKey: .hideStickerButton) ?? false
        self.hideScheduledButton = try container.decodeIfPresent(Bool.self, forKey: .hideScheduledButton) ?? false
        self.hideAutoremoveButton = try container.decodeIfPresent(Bool.self, forKey: .hideAutoremoveButton) ?? false
        self.hideCommandsButton = try container.decodeIfPresent(Bool.self, forKey: .hideCommandsButton) ?? false
        self.hideBotMenuButton = try container.decodeIfPresent(Bool.self, forKey: .hideBotMenuButton) ?? false
        self.hideAttachButton = try container.decodeIfPresent(Bool.self, forKey: .hideAttachButton) ?? false
        self.richChatListPreviews = try container.decodeIfPresent(Bool.self, forKey: .richChatListPreviews) ?? true
        self.ignorePartnerWallpapers = try container.decodeIfPresent(Bool.self, forKey: .ignorePartnerWallpapers) ?? false
        self.collapseJoinMessages = try container.decodeIfPresent(Bool.self, forKey: .collapseJoinMessages) ?? false
        self.hideServiceMessages = try container.decodeIfPresent(Bool.self, forKey: .hideServiceMessages) ?? false
        self.swipeRight = try container.decodeIfPresent(Int32.self, forKey: .swipeRight) ?? 6
        self.swipeLeft = try container.decodeIfPresent(Int32.self, forKey: .swipeLeft) ?? 1
        self.doubleTapOutgoing = try container.decodeIfPresent(Int32.self, forKey: .doubleTapOutgoing) ?? 0
        self.doubleTapIncoming = try container.decodeIfPresent(Int32.self, forKey: .doubleTapIncoming) ?? 0
        self.cleanTranscriptionFillers = try container.decodeIfPresent(Bool.self, forKey: .cleanTranscriptionFillers) ?? false
        self.transcriptionLanguage = try container.decodeIfPresent(Int32.self, forKey: .transcriptionLanguage) ?? 0
        self.translationFallback = try container.decodeIfPresent(Int32.self, forKey: .translationFallback) ?? 2
        self.translationEngine = try container.decodeIfPresent(Int32.self, forKey: .translationEngine) ?? ((try container.decodeIfPresent(Bool.self, forKey: .freeTranslation) ?? false) ? 1 : 0)
        self.showMiniAppDomain = try container.decodeIfPresent(Bool.self, forKey: .showMiniAppDomain) ?? true
        self.leakGuard = try container.decodeIfPresent(Bool.self, forKey: .leakGuard) ?? true
        self.streamerBlur = try container.decodeIfPresent(Bool.self, forKey: .streamerBlur) ?? false
        self.streamerMode = try container.decodeIfPresent(Bool.self, forKey: .streamerMode) ?? false
        self.sectionLockEnabled = try container.decodeIfPresent(Bool.self, forKey: .sectionLockEnabled) ?? false
        self.pinsFromMutedChats = try container.decodeIfPresent(Bool.self, forKey: .pinsFromMutedChats) ?? false
        self.hideStoryStrip = try container.decodeIfPresent(Bool.self, forKey: .hideStoryStrip) ?? false
        self.disableStoryCameraSwipe = try container.decodeIfPresent(Bool.self, forKey: .disableStoryCameraSwipe) ?? false
        self.confirmStoryOpen = try container.decodeIfPresent(Bool.self, forKey: .confirmStoryOpen) ?? false
        self.allowStoryRepost = try container.decodeIfPresent(Bool.self, forKey: .allowStoryRepost) ?? true
        self.startRoundVideoWithRearCamera = try container.decodeIfPresent(Bool.self, forKey: .startRoundVideoWithRearCamera) ?? false
        self.hideGalleryCamera = try container.decodeIfPresent(Bool.self, forKey: .hideGalleryCamera) ?? false
        self.hidePhoneInSettings = try container.decodeIfPresent(Bool.self, forKey: .hidePhoneInSettings) ?? false
        self.hideBusinessBotPanel = try container.decodeIfPresent(Bool.self, forKey: .hideBusinessBotPanel) ?? false
        self.businessBotPanelVisibilityOverrides = try container.decodeIfPresent([Int64: Bool].self, forKey: .businessBotPanelVisibilityOverrides) ?? [:]
        self.showOnlineInGroups = try container.decodeIfPresent(Bool.self, forKey: .showOnlineInGroups) ?? true
        self.showSecondsInMessages = try container.decodeIfPresent(Bool.self, forKey: .showSecondsInMessages) ?? false
        self.showSecondsInLastSeen = try container.decodeIfPresent(Bool.self, forKey: .showSecondsInLastSeen) ?? false
        self.showExactViewCounts = try container.decodeIfPresent(Bool.self, forKey: .showExactViewCounts) ?? false
        self.showChatCompanion = try container.decodeIfPresent(Bool.self, forKey: .showChatCompanion) ?? false
        self.showAgentTab = try container.decodeIfPresent(Bool.self, forKey: .showAgentTab) ?? false
        self.hideVoiceRecordButton = try container.decodeIfPresent(Bool.self, forKey: .hideVoiceRecordButton) ?? false
        self.hidePinnedMessageBar = try container.decodeIfPresent(Bool.self, forKey: .hidePinnedMessageBar) ?? false
        self.forceViewOnceVoice = try container.decodeIfPresent(Bool.self, forKey: .forceViewOnceVoice) ?? false
        self.hideGiftInputButton = try container.decodeIfPresent(Bool.self, forKey: .hideGiftInputButton) ?? false
        self.hideSimilarChannels = try container.decodeIfPresent(Bool.self, forKey: .hideSimilarChannels) ?? false
        self.hideBirthdays = try container.decodeIfPresent(Bool.self, forKey: .hideBirthdays) ?? false
        self.disableTelegramAI = try container.decodeIfPresent(Bool.self, forKey: .disableTelegramAI) ?? false
        self.disableTonWallet = try container.decodeIfPresent(Bool.self, forKey: .disableTonWallet) ?? false
        self.showOnlineCountAlways = try container.decodeIfPresent(Bool.self, forKey: .showOnlineCountAlways) ?? false
        self.hideProxySponsor = try container.decodeIfPresent(Bool.self, forKey: .hideProxySponsor) ?? false
        self.staticAnimatedAvatars = try container.decodeIfPresent(Bool.self, forKey: .staticAnimatedAvatars) ?? false
        self.sendInlineWithoutVia = try container.decodeIfPresent(Bool.self, forKey: .sendInlineWithoutVia) ?? false
        self.showNameInsteadOfPhone = try container.decodeIfPresent(Bool.self, forKey: .showNameInsteadOfPhone) ?? false
        self.hidePhoneEverywhere = try container.decodeIfPresent(Bool.self, forKey: .hidePhoneEverywhere) ?? false
        self.showMutualContactInHeader = try container.decodeIfPresent(Bool.self, forKey: .showMutualContactInHeader) ?? false
        self.showJoinDates = try container.decodeIfPresent(Bool.self, forKey: .showJoinDates) ?? false
        self.showInvisibleChars = try container.decodeIfPresent(Bool.self, forKey: .showInvisibleChars) ?? false
        self.cleanSentLinks = try container.decodeIfPresent(Bool.self, forKey: .cleanSentLinks) ?? false
        self.cleanOpenedLinks = try container.decodeIfPresent(Bool.self, forKey: .cleanOpenedLinks) ?? false
        self.hideForeignAgentLabels = try container.decodeIfPresent(Bool.self, forKey: .hideForeignAgentLabels) ?? false
        self.showMediaInfoInViewer = try container.decodeIfPresent(Bool.self, forKey: .showMediaInfoInViewer) ?? false
        self.freeTranslation = try container.decodeIfPresent(Bool.self, forKey: .freeTranslation) ?? false
        self.freeTranscription = try container.decodeIfPresent(Bool.self, forKey: .freeTranscription) ?? false
        self.roundVideoUltraWide = try container.decodeIfPresent(Bool.self, forKey: .roundVideoUltraWide) ?? false
        self.subToggles = try container.decodeIfPresent([String: Bool].self, forKey: .subToggles) ?? [:]
        self.spendLockEnabled = try container.decodeIfPresent(Bool.self, forKey: .spendLockEnabled) ?? false
        self.cameraResolution = try container.decodeIfPresent(Int32.self, forKey: .cameraResolution) ?? 1080
        self.cameraFrameRate = try container.decodeIfPresent(Int32.self, forKey: .cameraFrameRate) ?? 30
        self.roundVideoQuality = try container.decodeIfPresent(Int32.self, forKey: .roundVideoQuality) ?? 0
        self.uploadLiveActivity = try container.decodeIfPresent(Bool.self, forKey: .uploadLiveActivity) ?? true
        self.chatsTabBadgeIncludesMuted = try container.decodeIfPresent(Bool.self, forKey: .chatsTabBadgeIncludesMuted) ?? false
        self.webSocketConnection = try container.decodeIfPresent(Bool.self, forKey: .webSocketConnection) ?? false
        self.webSocketCloudflare = try container.decodeIfPresent(Bool.self, forKey: .webSocketCloudflare) ?? true
        self.webSocketWorkerDomains = try container.decodeIfPresent(String.self, forKey: .webSocketWorkerDomains) ?? ""
        self.webSocketCloudflareDomains = try container.decodeIfPresent(String.self, forKey: .webSocketCloudflareDomains) ?? ""
        self.showPlatformRestricted = try container.decodeIfPresent(Bool.self, forKey: .showPlatformRestricted) ?? false
        self.roundVideoMuted = try container.decodeIfPresent(Bool.self, forKey: .roundVideoMuted) ?? false
        self.newProfileScreen = try container.decodeIfPresent(Bool.self, forKey: .newProfileScreen) ?? false
        self.hideNewsTab = try container.decodeIfPresent(Bool.self, forKey: .hideNewsTab) ?? false
        self.subscribeToChats = try container.decodeIfPresent(Bool.self, forKey: .subscribeToChats) ?? false
    }

    public func sub(_ toggle: MadSubToggle) -> Bool {
        return self.subToggles[toggle.rawValue] ?? toggle.defaultValue
    }

    public func on(_ master: Bool, _ toggle: MadSubToggle) -> Bool {
        return master && self.sub(toggle)
    }

    public func isBusinessBotPanelVisible(peerId: Int64) -> Bool {
        if let value = self.businessBotPanelVisibilityOverrides[peerId] {
            return value
        }
        return !self.hideBusinessBotPanel
    }

    public static let defaultSettings = InterfaceTuningSettings(
        concealBottomBar: false,
        showContactsShortcut: true,
        showCallsShortcut: true,
        showTabLabels: true,
        showSearchShortcut: true,
        stretchBottomBar: false,
        showAppBadge: true,
        classicDesign: false,
        showProfileIdentifiers: false,
        showDataCenter: false,
        showRegistrationDate: false,
        showChatCreationDate: false,
        showCallbackData: false,
        hideStoryStrip: false,
        disableStoryCameraSwipe: false,
        confirmStoryOpen: false,
        allowStoryRepost: true,
        startRoundVideoWithRearCamera: false,
        hideGalleryCamera: false,
        hidePhoneInSettings: false,
        hideBusinessBotPanel: false,
        businessBotPanelVisibilityOverrides: [:]
    )
}

public final class InterfaceTuningSettingsStore {
    public static let shared = InterfaceTuningSettingsStore()
    public static let didChangeNotification = Notification.Name("InterfaceTuningSettingsStore.didChange")

    private let defaults: UserDefaults
    private let key = "interfaceTuningSettings.v1"
    private let lock = NSLock()
    private var cachedValue: InterfaceTuningSettings

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: self.key), let value = try? JSONDecoder().decode(InterfaceTuningSettings.self, from: data) {
            self.cachedValue = value
        } else {
            self.cachedValue = .defaultSettings
        }
        TimeSecondsDisplay.update(self.cachedValue)
        MadContentRestrictions.ignoresPlatformRestrictions = self.cachedValue.showPlatformRestricted
    }

    public var current: InterfaceTuningSettings {
        self.lock.lock()
        if let data = self.defaults.data(forKey: self.key), let value = try? JSONDecoder().decode(InterfaceTuningSettings.self, from: data) {
            self.cachedValue = value
        }
        let value = self.cachedValue
        self.lock.unlock()
        return value
    }

    public var cached: InterfaceTuningSettings {
        self.lock.lock()
        let value = self.cachedValue
        self.lock.unlock()
        return value
    }

    @discardableResult
    public func update(_ f: (InterfaceTuningSettings) -> InterfaceTuningSettings) -> InterfaceTuningSettings {
        self.lock.lock()
        let currentValue: InterfaceTuningSettings
        if let data = self.defaults.data(forKey: self.key), let value = try? JSONDecoder().decode(InterfaceTuningSettings.self, from: data) {
            currentValue = value
        } else {
            currentValue = self.cachedValue
        }
        let updatedValue = f(currentValue)
        self.cachedValue = updatedValue
        if let data = try? JSONEncoder().encode(updatedValue) {
            self.defaults.set(data, forKey: self.key)
        }
        self.lock.unlock()
        TimeSecondsDisplay.update(updatedValue)
        MadContentRestrictions.ignoresPlatformRestrictions = updatedValue.showPlatformRestricted

        NotificationCenter.default.post(name: Self.didChangeNotification, object: nil)
        return updatedValue
    }
}

public func interfaceTuningSettingsSignal() -> Signal<InterfaceTuningSettings, NoError> {
    return Signal { subscriber in
        subscriber.putNext(InterfaceTuningSettingsStore.shared.current)
        let observer = NotificationCenter.default.addObserver(
            forName: InterfaceTuningSettingsStore.didChangeNotification,
            object: nil,
            queue: nil,
            using: { _ in
                subscriber.putNext(InterfaceTuningSettingsStore.shared.current)
            }
        )
        return ActionDisposable {
            NotificationCenter.default.removeObserver(observer)
        }
    }
    |> distinctUntilChanged
}

public enum TimeSecondsDisplay {
    private static let lock = NSLock()
    private static var loaded = false
    private static var messages = false
    private static var lastSeen = false

    static func update(_ settings: InterfaceTuningSettings) {
        lock.lock()
        loaded = true
        messages = settings.showSecondsInMessages
        lastSeen = settings.showSecondsInLastSeen
        lock.unlock()
    }

    private static func ensureLoaded() {
        lock.lock()
        let isLoaded = loaded
        lock.unlock()
        if !isLoaded {
            _ = InterfaceTuningSettingsStore.shared
        }
    }

    public static var inMessages: Bool {
        ensureLoaded()
        lock.lock()
        defer {
            lock.unlock()
        }
        return messages
    }

    public static var inLastSeen: Bool {
        ensureLoaded()
        lock.lock()
        defer {
            lock.unlock()
        }
        return lastSeen
    }
}
