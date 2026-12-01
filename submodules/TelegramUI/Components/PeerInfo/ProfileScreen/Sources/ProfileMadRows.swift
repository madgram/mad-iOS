import Foundation
import UIKit
import TelegramCore
import TelegramPresentationData
import TelegramStringFormatting
import TelegramUIPreferences
import AccountContext
import PeerInfoData
import ProfileModel
import MadProfileLinks
import MadProfileLinksCore

func madProfileVerification(peerId: EnginePeer.Id) -> PeerVerification? {
    guard let mark = PeerBadgeRegistryStore.shared.mark(peerId: peerId), let fileId = mark.emojiFileId else {
        return nil
    }
    return PeerVerification(botId: peerId, iconFileId: fileId, description: mark.description, descriptionEntities: [])
}

private let madRepositoryUrl = "https://github.com/yar2slav/Madgram-iOS"
private let madReleasesChannelUrl = "https://t.me/+q-f1-sOLGjAzMjEy"
private let madAccountsListLimit = 3

extension ProfileSnapshot {
    mutating func applyMad(data: PeerInfoScreenData, context: AccountContext, presentationData: PresentationData) {
        guard !self.isMediaOnly, let peer = data.peer else {
            return
        }
        let settings = InterfaceTuningSettingsStore.shared.current
        let strings = presentationData.strings
        let more = strings.localFeatures.more
        let interfaceStrings = strings.localFeatures.interfaceTuning
        let accountPeerId = context.account.peerId

        self.verificationIconFileId = madMarkIconFileId(peerId: peer.id, official: self.verificationIconFileId)

        var infoRows: [ProfileMadRow] = []
        if case let .user(user) = peer {
            let isOwn = user.id == accountPeerId
            let hidesPhone = isOwn ? settings.on(settings.hidePhoneEverywhere, .phoneMine) : settings.on(settings.hidePhoneEverywhere, .phoneOthers)
            if hidesPhone {
                self.phone = nil
            }
            if self.bot == nil && !self.hasVerification && (data.cachedData as? CachedUserData)?.verification == nil && madProfileVerification(peerId: user.id) != nil {
                self.hasVerification = true
            }

            if settings.showRegistrationDate, let registrationDate = (data.cachedData as? CachedUserData)?.peerStatusSettings?.registrationDate {
                let isApproximate = registrationDate.hasPrefix("~")
                let normalized = isApproximate ? String(registrationDate.dropFirst()) : registrationDate
                let components = normalized.components(separatedBy: ".")
                if components.count == 2, let month = Int32(components[0]), let year = Int32(components[1]) {
                    let formatted = stringForMonth(strings: strings, month: month - 1, ofYear: year - 1900)
                    infoRows.append(ProfileMadRow(id: "registrationDate", label: interfaceStrings.registrationDateLabel, value: isApproximate ? "≈ \(formatted)" : formatted))
                }
            }
            if settings.on(settings.showJoinDates, .joinDateMembers), let entry = MadJoinDateCache.shared.entry(userId: user.id) {
                let value = stringForDate(timestamp: entry.date, strings: strings) + (entry.groupTitle.isEmpty ? "" : " · " + entry.groupTitle)
                infoRows.append(ProfileMadRow(id: "memberSince", label: more.memberSince, value: value))
            }
            if user.botInfo == nil, !isOwn, data.isContact || user.flags.contains(.mutualContact) {
                infoRows.append(ProfileMadRow(id: "mutualContact", label: more.contactLabel, value: user.flags.contains(.mutualContact) ? more.contactMutual : more.contactNotMutual))
            }

            self.madSections = madProfileSections(user: user, isOwn: isOwn, accountPeerId: accountPeerId, strings: strings)
        } else if case let .channel(channel) = peer {
            if settings.on(settings.showJoinDates, .joinDateMine), case .member = channel.participationStatus, channel.creationDate != 0 {
                infoRows.append(ProfileMadRow(id: "youJoined", label: more.youJoined, value: stringForDate(timestamp: channel.creationDate, strings: strings)))
            }
        } else if case let .legacyGroup(group) = peer {
            if settings.showChatCreationDate, group.creationDate != 0 {
                infoRows.append(ProfileMadRow(id: "chatCreationDate", label: interfaceStrings.chatCreationDateLabel, value: stringForDate(timestamp: group.creationDate, strings: strings)))
            }
        }
        self.madInfoRows = infoRows
    }
}

private func madProfileSections(user: TelegramUser, isOwn: Bool, accountPeerId: EnginePeer.Id, strings: PresentationStrings) -> [ProfileMadSection] {
    let more = strings.localFeatures.more
    let accountStrings = more.accounts
    var sections: [ProfileMadSection] = []

    if let activity = MadLinksActivityCache.shared.activity(accountPeerId: accountPeerId, peerId: user.id) {
        var rows: [ProfileMadRow] = []
        if let game = activity.game {
            rows.append(ProfileMadRow(id: "activity.game", label: accountStrings.nowPlaying, value: game.name, action: game.url.map { .madOpenUrl($0) }, kind: .activityGame))
        }
        if let music = activity.music {
            rows.append(ProfileMadRow(id: "activity.music", label: accountStrings.nowListening, value: music.title, action: music.url.map { .madOpenUrl($0) }, kind: .activityMusic))
        }
        if !rows.isEmpty {
            sections.append(ProfileMadSection(id: "activity", header: nil, rows: rows))
        }
    }

    let profile = MadLinksCache.shared.profile(accountPeerId: accountPeerId, peerId: user.id)
    let accounts = profile?.accounts.filter { $0.visible } ?? []
    if let profile, !accounts.isEmpty {
        let headerAction = isOwn ? ProfileMadHeaderAction(title: accountStrings.edit, action: .madOpenAccounts) : ProfileMadHeaderAction(title: accountStrings.report, action: .madReport)
        var rows: [ProfileMadRow] = []
        switch profile.design {
        case .row:
            rows.append(ProfileMadRow(id: "accounts.row", label: accountStrings.title, value: accounts.map(\.title).joined(separator: ", "), kind: .accountsRow))
        case .list:
            let limit = accounts.count > madAccountsListLimit ? madAccountsListLimit : accounts.count
            for account in accounts.prefix(limit) {
                rows.append(ProfileMadRow(id: "account.\(account.id)", label: MadLinksPlatformInfo.name(account.platform), value: account.title, action: account.url.map { .madOpenUrl($0) }, kind: .account(account.id)))
            }
            if accounts.count > limit {
                rows.append(ProfileMadRow(id: "accounts.all", label: "", value: accountStrings.allAccounts(accounts.count), action: .madOpenAccountsList, kind: .more))
            }
        }
        sections.append(ProfileMadSection(id: "accounts", header: accountStrings.title.uppercased(), headerAction: headerAction, rows: rows))
    } else if isOwn {
        sections.append(ProfileMadSection(id: "accounts", header: accountStrings.title.uppercased(), headerAction: ProfileMadHeaderAction(title: accountStrings.edit, action: .madOpenAccounts), rows: [
            ProfileMadRow(id: "accounts.add", label: "", value: accountStrings.addTitle, action: .madOpenAccounts, kind: .more)
        ]))
    }

    if user.id.isMadLocalChat {
        sections.append(ProfileMadSection(id: "madLinks", header: nil, rows: [
            ProfileMadRow(id: "madLinks.repository", label: more.madRepository, value: "github.com/yar2slav/Madgram-iOS", isAccent: true, action: .madOpenUrl(madRepositoryUrl)),
            ProfileMadRow(id: "madLinks.releases", label: more.madReleasesChannel, value: "t.me/+q-f1-sOLGjAzMjEy", isAccent: true, action: .madOpenUrl(madReleasesChannelUrl))
        ]))
    }
    return sections
}

extension ProfileScreenComponent {
    static func madCardRow(_ madRow: ProfileMadRow, peerId: EnginePeer.Id?, context: AccountContext, theme: PresentationTheme, strings: PresentationStrings, colors: ProfileInfoCardView.Colors, fontSize: CGFloat, contents: inout [String: ProfileInfoRowCustomContent], openUrl: @escaping (String) -> Void) -> ProfileInfoCardView.Row? {
        guard let peerId else {
            return nil
        }
        let accountPeerId = context.account.peerId
        let rowColors = ProfileMadRowColors(
            primary: colors.value,
            secondary: colors.label,
            accent: colors.accentAction,
            disabled: theme.list.itemDisabledTextColor,
            verified: theme.list.itemCheckColors.fillColor,
            separator: colors.separator,
            fontSize: fontSize,
            disclosureArrow: PresentationResourcesItemList.disclosureArrowImage(theme)
        )
        let iconTextInset = ProfileInfoCardView.horizontalInset + ProfileMadAccountRowContent.iconSize + 12.0
        switch madRow.kind {
        case .text:
            return nil
        case .accountsRow:
            let accounts = MadLinksCache.shared.profile(accountPeerId: accountPeerId, peerId: peerId)?.accounts.filter { $0.visible } ?? []
            guard !accounts.isEmpty else {
                return nil
            }
            let content = (contents[madRow.id] as? ProfileMadAccountsRowContent) ?? ProfileMadAccountsRowContent()
            contents[madRow.id] = content
            content.accounts = accounts
            content.colors = rowColors
            content.onAccount = { account in
                if let url = account.url {
                    openUrl(url)
                }
            }
            return ProfileInfoCardView.Row(id: madRow.id, label: "", value: NSAttributedString(), hasTap: false, hasMenu: false, accessibilityLabel: madRow.label, custom: content)
        case let .account(accountId):
            guard let account = MadLinksCache.shared.profile(accountPeerId: accountPeerId, peerId: peerId)?.accounts.first(where: { $0.id == accountId }) else {
                return nil
            }
            let content = (contents[madRow.id] as? ProfileMadAccountRowContent) ?? ProfileMadAccountRowContent()
            contents[madRow.id] = content
            content.content = .account(account)
            content.colors = rowColors
            return ProfileInfoCardView.Row(id: madRow.id, label: "", value: NSAttributedString(), hasTap: madRow.action != nil, hasMenu: false, accessibilityLabel: madRow.label, custom: content, separatorInset: iconTextInset)
        case .more:
            let content = (contents[madRow.id] as? ProfileMadAccountRowContent) ?? ProfileMadAccountRowContent()
            contents[madRow.id] = content
            content.content = .more(madRow.value)
            content.colors = rowColors
            return ProfileInfoCardView.Row(id: madRow.id, label: "", value: NSAttributedString(), hasTap: madRow.action != nil, hasMenu: false, accessibilityLabel: madRow.value, custom: content)
        case .activityGame, .activityMusic:
            guard let activity = MadLinksActivityCache.shared.activity(accountPeerId: accountPeerId, peerId: peerId) else {
                return nil
            }
            let activityContent: ProfileMadActivityRowContent.Content
            if case .activityGame = madRow.kind, let game = activity.game {
                activityContent = .game(game)
            } else if case .activityMusic = madRow.kind, let music = activity.music {
                activityContent = .music(music)
            } else {
                return nil
            }
            let content = (contents[madRow.id] as? ProfileMadActivityRowContent) ?? ProfileMadActivityRowContent()
            contents[madRow.id] = content
            content.content = activityContent
            content.colors = rowColors
            content.strings = strings
            return ProfileInfoCardView.Row(id: madRow.id, label: "", value: NSAttributedString(), hasTap: madRow.action != nil, hasMenu: false, accessibilityLabel: madRow.label, custom: content, separatorInset: ProfileInfoCardView.horizontalInset + 56.0 + 12.0)
        }
    }
}
