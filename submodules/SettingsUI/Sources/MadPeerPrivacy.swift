import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import AccountContext

private enum MadPrivacyField: Int32, CaseIterable {
    case presence
    case profilePhoto
    case phoneNumber
    case bio
    case birthday
    case giftsAutoSave
    case voiceCalls
    case forwards

    var type: UpdateSelectiveAccountPrivacySettingsType {
        switch self {
        case .presence:
            return .presence
        case .profilePhoto:
            return .profilePhoto
        case .phoneNumber:
            return .phoneNumber
        case .bio:
            return .bio
        case .birthday:
            return .birthday
        case .giftsAutoSave:
            return .giftsAutoSave
        case .voiceCalls:
            return .voiceCalls
        case .forwards:
            return .forwards
        }
    }

    func value(_ settings: AccountPrivacySettings) -> SelectivePrivacySettings {
        switch self {
        case .presence:
            return settings.presence
        case .profilePhoto:
            return settings.profilePhoto
        case .phoneNumber:
            return settings.phoneNumber
        case .bio:
            return settings.bio
        case .birthday:
            return settings.birthday
        case .giftsAutoSave:
            return settings.giftsAutoSave
        case .voiceCalls:
            return settings.voiceCalls
        case .forwards:
            return settings.forwards
        }
    }

    func title(_ pack: MadgramPackFeatureStrings) -> String {
        switch self {
        case .presence:
            return pack.privacyPresence
        case .profilePhoto:
            return pack.privacyPhoto
        case .phoneNumber:
            return pack.privacyPhone
        case .bio:
            return pack.privacyBio
        case .birthday:
            return pack.privacyBirthday
        case .giftsAutoSave:
            return pack.privacyGifts
        case .voiceCalls:
            return pack.privacyCalls
        case .forwards:
            return pack.privacyForwards
        }
    }
}

private func madCanSee(_ settings: SelectivePrivacySettings, peerId: EnginePeer.Id?, isContact: Bool) -> Bool {
    switch settings {
    case let .enableEveryone(disableFor):
        return peerId.flatMap { disableFor[$0] } == nil
    case let .enableContacts(enableFor, disableFor, _, _):
        if let peerId {
            if disableFor[peerId] != nil {
                return false
            }
            if enableFor[peerId] != nil {
                return true
            }
        }
        return isContact
    case let .disableEveryone(enableFor, _, _, _):
        return peerId.flatMap { enableFor[$0] } != nil
    }
}

private func madSetVisible(_ settings: SelectivePrivacySettings, peer: EnginePeer, visible: Bool, isContact: Bool) -> SelectivePrivacySettings {
    let privacyPeer = SelectivePrivacyPeer(peer: peer, participantCount: nil)
    switch settings {
    case var .enableEveryone(disableFor):
        disableFor[peer.id] = visible ? nil : privacyPeer
        return .enableEveryone(disableFor: disableFor)
    case .enableContacts(var enableFor, var disableFor, let enableForPremium, let enableForBots):
        enableFor[peer.id] = nil
        disableFor[peer.id] = nil
        if visible && !isContact {
            enableFor[peer.id] = privacyPeer
        } else if !visible {
            disableFor[peer.id] = privacyPeer
        }
        return .enableContacts(enableFor: enableFor, disableFor: disableFor, enableForPremium: enableForPremium, enableForBots: enableForBots)
    case .disableEveryone(var enableFor, let enableForCloseFriends, let enableForPremium, let enableForBots):
        enableFor[peer.id] = visible ? privacyPeer : nil
        return .disableEveryone(enableFor: enableFor, enableForCloseFriends: enableForCloseFriends, enableForPremium: enableForPremium, enableForBots: enableForBots)
    }
}

private final class MadPeerPrivacyArguments {
    let toggle: (MadPrivacyField, Bool) -> Void
    let selectViewer: (Int32) -> Void

    init(toggle: @escaping (MadPrivacyField, Bool) -> Void, selectViewer: @escaping (Int32) -> Void) {
        self.toggle = toggle
        self.selectViewer = selectViewer
    }
}

private enum MadPeerPrivacyEntry: ItemListNodeEntry {
    case viewer(Int32, String, Bool)
    case viewerLink(Int32, String)
    case header(String)
    case toggle(MadPrivacyField, String, Bool, Bool)
    case value(MadPrivacyField, String, String)
    case info(String)

    var section: ItemListSectionId {
        switch self {
        case .viewer:
            return 0
        case .viewerLink:
            return 1
        default:
            return 1
        }
    }

    var stableId: Int32 {
        switch self {
        case let .viewer(index, _, _):
            return index
        case let .viewerLink(index, _):
            return 20 + index
        case .header:
            return 10
        case let .toggle(field, _, _, _), let .value(field, _, _):
            return 20 + field.rawValue
        case .info:
            return 100
        }
    }

    static func <(lhs: MadPeerPrivacyEntry, rhs: MadPeerPrivacyEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    static func ==(lhs: MadPeerPrivacyEntry, rhs: MadPeerPrivacyEntry) -> Bool {
        switch (lhs, rhs) {
        case let (.viewer(a, b, c), .viewer(d, e, f)):
            return a == d && b == e && c == f
        case let (.viewerLink(a, b), .viewerLink(c, d)):
            return a == c && b == d
        case let (.header(a), .header(b)), let (.info(a), .info(b)):
            return a == b
        case let (.toggle(a, b, c, d), .toggle(e, f, g, h)):
            return a == e && b == f && c == g && d == h
        case let (.value(a, b, c), .value(d, e, f)):
            return a == d && b == e && c == f
        default:
            return false
        }
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! MadPeerPrivacyArguments
        switch self {
        case let .viewer(index, title, selected):
            return ItemListCheckboxItem(presentationData: presentationData, title: title, style: .left, checked: selected, zeroSeparatorInsets: false, sectionId: self.section, action: {
                arguments.selectViewer(index)
            })
        case let .viewerLink(index, title):
            return ItemListDisclosureItem(presentationData: presentationData, title: title, label: "", sectionId: self.section, style: .blocks, action: {
                arguments.selectViewer(index)
            })
        case let .header(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .toggle(field, title, value, enabled):
            return ItemListSwitchItem(presentationData: presentationData, title: title, value: value, enabled: enabled, maximumNumberOfLines: 2, sectionId: self.section, style: .blocks, updated: { value in
                arguments.toggle(field, value)
            })
        case let .value(_, title, label):
            return ItemListDisclosureItem(presentationData: presentationData, title: title, label: label, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: nil)
        case let .info(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

public func madPeerPrivacyController(context: AccountContext, peer: EnginePeer) -> ViewController {
    let settingsPromise = Promise<AccountPrivacySettings?>(nil)
    settingsPromise.set(context.engine.privacy.requestAccountPrivacySettings() |> map(Optional.init))
    let isContactSignal = context.engine.data.get(TelegramEngine.EngineData.Item.Peer.IsContact(id: peer.id))
    let busy = ValuePromise<Bool>(false, ignoreRepeated: true)
    let disposable = MetaDisposable()

    let arguments = MadPeerPrivacyArguments(toggle: { field, visible in
        busy.set(true)
        disposable.set((combineLatest(context.engine.privacy.requestAccountPrivacySettings(), isContactSignal)
        |> take(1)
        |> mapToSignal { settings, isContact -> Signal<AccountPrivacySettings, NoError> in
            let updated = madSetVisible(field.value(settings), peer: peer, visible: visible, isContact: isContact)
            return context.engine.privacy.updateSelectiveAccountPrivacySettings(type: field.type, settings: updated)
            |> mapToSignal { _ -> Signal<AccountPrivacySettings, NoError> in
                return .complete()
            }
            |> then(context.engine.privacy.requestAccountPrivacySettings())
        }
        |> deliverOnMainQueue).start(next: { settings in
            settingsPromise.set(.single(settings))
            busy.set(false)
        }))
    }, selectViewer: { _ in })

    let signal = combineLatest(context.sharedContext.presentationData, settingsPromise.get(), isContactSignal, busy.get())
    |> map { presentationData, settings, isContact, busy -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let pack = presentationData.strings.localFeatures.more.pack
        var entries: [MadPeerPrivacyEntry] = []
        if let settings {
            entries.append(.header(pack.privacyForPeerSection(peer.compactDisplayTitle).uppercased()))
            for field in MadPrivacyField.allCases {
                entries.append(.toggle(field, field.title(pack), madCanSee(field.value(settings), peerId: peer.id, isContact: isContact), !busy))
            }
            entries.append(.info(pack.privacyForPeerInfo))
        }
        return (
            ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(pack.privacyForPeer), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back), animateChanges: false),
            (ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, emptyStateItem: settings == nil ? ItemListLoadingIndicatorEmptyStateItem(theme: presentationData.theme) : nil), arguments)
        )
    }
    |> afterDisposed {
        disposable.dispose()
    }
    return ItemListController(context: context, state: signal)
}

public var madProfilePreviewFactory: ((AccountContext, String, EnginePeer.Id?, Bool, AccountPrivacySettings) -> ViewController?)?

public func madHowOthersSeeMeController(context: AccountContext) -> ViewController {
    var pushControllerImpl: ((ViewController) -> Void)?
    let arguments = MadPeerPrivacyArguments(toggle: { _, _ in }, selectViewer: { index in
        let pack = context.sharedContext.currentPresentationData.with { $0 }.strings.localFeatures.more.pack
        let _ = (context.engine.privacy.requestAccountPrivacySettings()
        |> take(1)
        |> deliverOnMainQueue).start(next: { privacy in
            let title = index == 1 ? pack.howSeeMeContact : pack.howSeeMeStranger
            if let controller = madProfilePreviewFactory?(context, title, nil, index == 1, privacy) {
                pushControllerImpl?(controller)
            }
        })
    })

    let signal = context.sharedContext.presentationData
    |> map { presentationData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let pack = presentationData.strings.localFeatures.more.pack
        let entries: [MadPeerPrivacyEntry] = [
            .header(pack.howSeeMeSection.uppercased()),
            .viewerLink(0, pack.howSeeMeStranger),
            .viewerLink(1, pack.howSeeMeContact),
            .info(pack.howSeeMeInfo)
        ]
        return (
            ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(pack.howSeeMe), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back), animateChanges: false),
            (ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks), arguments)
        )
    }
    let controller = ItemListController(context: context, state: signal)
    pushControllerImpl = { [weak controller] c in
        controller?.push(c)
    }
    return controller
}
