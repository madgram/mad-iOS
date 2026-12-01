import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import AccountContext

private enum MadHiddenFoldersEntry: ItemListNodeEntry {
    case folder(Int32, Int32, String, String)
    case empty(String)
    case info(String)

    var section: ItemListSectionId {
        return 0
    }

    var stableId: Int32 {
        switch self {
        case let .folder(index, _, _, _):
            return 10 + index
        case .empty:
            return 1
        case .info:
            return 100000
        }
    }

    static func <(lhs: MadHiddenFoldersEntry, rhs: MadHiddenFoldersEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    static func ==(lhs: MadHiddenFoldersEntry, rhs: MadHiddenFoldersEntry) -> Bool {
        switch (lhs, rhs) {
        case let (.folder(a, b, c, d), .folder(e, f, g, h)):
            return a == e && b == f && c == g && d == h
        case let (.empty(a), .empty(b)), let (.info(a), .info(b)):
            return a == b
        default:
            return false
        }
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let unhide = arguments as! (Int32) -> Void
        switch self {
        case let .folder(_, id, title, label):
            return ItemListDisclosureItem(presentationData: presentationData, title: title, label: label, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: {
                unhide(id)
            })
        case let .empty(text), let .info(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

func madHiddenFoldersController(context: AccountContext) -> ViewController {
    let accountPeerId = context.account.peerId.toInt64()
    let unhide: (Int32) -> Void = { id in
        MadStores.setFolderHidden(false, id: id, accountPeerId: accountPeerId)
    }
    let signal = combineLatest(context.sharedContext.presentationData, MadStores.hiddenFolders.signal(), context.engine.peers.currentChatListFilters())
    |> map { presentationData, hidden, filters -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let pack = presentationData.strings.localFeatures.more.pack
        let ids = hidden[accountPeerId] ?? []
        var entries: [MadHiddenFoldersEntry] = []
        var index: Int32 = 0
        for filter in filters {
            guard case let .filter(id, title, _, _) = filter, ids.contains(id) else {
                continue
            }
            entries.append(.folder(index, id, title.text, pack.showFolder))
            index += 1
        }
        if entries.isEmpty {
            entries.append(.empty(pack.hiddenFoldersEmpty))
        }
        entries.append(.info(pack.chatListInfo))
        return (
            ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(pack.hiddenFolders), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back), animateChanges: true),
            (ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks), unhide)
        )
    }
    return ItemListController(context: context, state: signal)
}
