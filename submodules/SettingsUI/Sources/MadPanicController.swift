import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import AccountContext
import MadLockUI
import AlertUI
import PresentationDataUtils

private final class MadPanicArguments {
    let setCode: () -> Void
    let removeCode: () -> Void
    let toggleAccount: (Int64) -> Void

    init(setCode: @escaping () -> Void, removeCode: @escaping () -> Void, toggleAccount: @escaping (Int64) -> Void) {
        self.setCode = setCode
        self.removeCode = removeCode
        self.toggleAccount = toggleAccount
    }
}

private enum MadPanicEntry: ItemListNodeEntry {
    case setCode(String)
    case removeCode(String)
    case accountsHeader(String)
    case account(Int32, Int64, String, Bool)
    case info(String)

    var section: ItemListSectionId {
        switch self {
        case .setCode, .removeCode:
            return 0
        case .accountsHeader, .account, .info:
            return 1
        }
    }

    var stableId: Int32 {
        switch self {
        case .setCode:
            return 0
        case .removeCode:
            return 1
        case .accountsHeader:
            return 2
        case let .account(index, _, _, _):
            return 10 + index
        case .info:
            return 10000
        }
    }

    static func <(lhs: MadPanicEntry, rhs: MadPanicEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    static func ==(lhs: MadPanicEntry, rhs: MadPanicEntry) -> Bool {
        switch (lhs, rhs) {
        case let (.setCode(a), .setCode(b)), let (.removeCode(a), .removeCode(b)), let (.accountsHeader(a), .accountsHeader(b)), let (.info(a), .info(b)):
            return a == b
        case let (.account(a, b, c, d), .account(e, f, g, h)):
            return a == e && b == f && c == g && d == h
        default:
            return false
        }
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! MadPanicArguments
        switch self {
        case let .setCode(title):
            return ItemListActionItem(presentationData: presentationData, title: title, kind: .generic, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.setCode()
            })
        case let .removeCode(title):
            return ItemListActionItem(presentationData: presentationData, title: title, kind: .destructive, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                arguments.removeCode()
            })
        case let .accountsHeader(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .account(_, peerId, title, checked):
            return ItemListCheckboxItem(presentationData: presentationData, title: title, style: .left, checked: checked, zeroSeparatorInsets: false, sectionId: self.section, action: {
                arguments.toggleAccount(peerId)
            })
        case let .info(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

func madPanicController(context: AccountContext) -> ViewController {
    let version = ValuePromise<Int>(0, ignoreRepeated: false)
    var counter = 0
    let bump = {
        counter += 1
        version.set(counter)
    }
    var presentControllerImpl: ((ViewController) -> Void)?
    let strings = { context.sharedContext.currentPresentationData.with { $0 }.strings }

    let arguments = MadPanicArguments(setCode: {
        let _ = (context.sharedContext.accountManager.accessChallengeData()
        |> take(1)
        |> deliverOnMainQueue).start(next: { view in
            let data = view.data
            let digits: Int?
            switch data.passcodeKind {
            case .digits4:
                digits = 4
            case .digits6:
                digits = 6
            default:
                digits = nil
            }
            guard data.isLockable || MadLock.hasPassword else {
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                presentControllerImpl?(textAlertController(context: context, title: presentationData.strings.localFeatures.more.pack.panicCode, text: presentationData.strings.localFeatures.more.pack.panicNeedsLock, actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]))
                return
            }
            let start = {
                MadLock.presentPanicSetup(requiredDigits: data.isLockable ? digits : (MadLock.kind == .pin ? MadLock.pinLength : nil), strings: strings(), completion: { _ in
                    bump()
                })
            }
            if MadLock.hasPanicCode {
                MadLock.requireUnlock(strings: strings(), completion: { success in
                    if success {
                        start()
                    }
                })
            } else {
                start()
            }
        })
    }, removeCode: {
        MadLock.requireUnlock(strings: strings(), completion: { success in
            if success {
                MadLock.removePanicCode()
                bump()
            }
        })
    }, toggleAccount: { peerId in
        MadPanicHook.keepAccounts.update { value in
            var value = value
            if value.contains(peerId) {
                value.remove(peerId)
            } else {
                value.insert(peerId)
            }
            return value
        }
    })

    let accounts = context.sharedContext.activeAccountContexts
    |> mapToSignal { accounts -> Signal<[(Int64, String)], NoError> in
        let contexts = accounts.accounts.map { $0.1 }
        return combineLatest(contexts.map { accountContext -> Signal<(Int64, String), NoError> in
            return accountContext.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: accountContext.account.peerId))
            |> map { peer -> (Int64, String) in
                let presentationData = accountContext.sharedContext.currentPresentationData.with { $0 }
                let title = peer?.displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder) ?? ""
                return (accountContext.account.peerId.toInt64(), title)
            }
        })
    }

    let signal = combineLatest(context.sharedContext.presentationData, version.get(), accounts, MadPanicHook.keepAccounts.signal())
    |> map { presentationData, _, accounts, keep -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let pack = presentationData.strings.localFeatures.more.pack
        var entries: [MadPanicEntry] = []
        if MadLock.hasPanicCode {
            entries.append(.setCode(pack.panicChange))
            entries.append(.removeCode(pack.panicRemove))
        } else {
            entries.append(.setCode(pack.panicSet))
        }
        entries.append(.accountsHeader(pack.panicAccountsSection.uppercased()))
        for (index, account) in accounts.enumerated() {
            entries.append(.account(Int32(index), account.0, account.1, !keep.contains(account.0)))
        }
        entries.append(.info(pack.panicInfo))
        return (
            ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(pack.panicCode), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back), animateChanges: true),
            (ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks), arguments)
        )
    }

    let controller = ItemListController(context: context, state: signal)
    presentControllerImpl = { [weak controller] c in
        controller?.present(c, in: .window(.root))
    }
    return controller
}
