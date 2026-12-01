import AccountContext
import Display
import Foundation
import ItemListPeerItem
import ItemListUI
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import UIKit

private final class LocalMessageArchiveTopChatsArguments {
    let context: AccountContext
    let openPeer: (EnginePeer) -> Void

    init(context: AccountContext, openPeer: @escaping (EnginePeer) -> Void) {
        self.context = context
        self.openPeer = openPeer
    }
}

private enum LocalMessageArchiveTopChatsEntry: ItemListNodeEntry {
    case header(String)
    case empty(String)
    case peer(Int32, EnginePeer, String)
    case info(String)

    var section: ItemListSectionId {
        return 0
    }

    var stableId: Int32 {
        switch self {
        case .header:
            return 0
        case .empty:
            return 1
        case let .peer(index, _, _):
            return 100 + index
        case .info:
            return Int32.max
        }
    }

    static func == (lhs: LocalMessageArchiveTopChatsEntry, rhs: LocalMessageArchiveTopChatsEntry) -> Bool {
        switch (lhs, rhs) {
        case let (.header(lhsText), .header(rhsText)), let (.empty(lhsText), .empty(rhsText)), let (.info(lhsText), .info(rhsText)):
            return lhsText == rhsText
        case let (.peer(lhsIndex, lhsPeer, lhsText), .peer(rhsIndex, rhsPeer, rhsText)):
            return lhsIndex == rhsIndex && lhsPeer == rhsPeer && lhsText == rhsText
        default:
            return false
        }
    }

    static func < (lhs: LocalMessageArchiveTopChatsEntry, rhs: LocalMessageArchiveTopChatsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! LocalMessageArchiveTopChatsArguments
        switch self {
        case let .header(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .empty(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .info(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .peer(_, peer, text):
            return ItemListPeerItem(
                presentationData: presentationData,
                systemStyle: .glass,
                dateTimeFormat: presentationData.dateTimeFormat,
                nameDisplayOrder: presentationData.nameDisplayOrder,
                context: arguments.context,
                peer: peer,
                presence: nil,
                text: .text(text, .secondary),
                label: .none,
                editing: ItemListPeerItemEditing(editable: false, editing: false, revealed: false),
                switchValue: nil,
                enabled: true,
                selectable: true,
                sectionId: self.section,
                action: {
                    arguments.openPeer(peer)
                },
                setPeerIdWithRevealedOptions: { _, _ in
                },
                removePeer: { _ in
                }
            )
        }
    }
}

public func localMessageArchiveTopChatsController(context: AccountContext) -> ViewController {
    var openPeerImpl: ((EnginePeer) -> Void)?
    let arguments = LocalMessageArchiveTopChatsArguments(context: context, openPeer: { peer in
        openPeerImpl?(peer)
    })

    let stats = Promise<[DeletedMessageArchivePeerStats]?>()
    stats.set(.single(nil) |> then(context.engine.messages.deletedMessageArchivePeerStats() |> map(Optional.init)))

    let signal = combineLatest(context.sharedContext.presentationData, stats.get())
    |> map { presentationData, stats -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let more = presentationData.strings.localFeatures.more
        var entries: [LocalMessageArchiveTopChatsEntry] = []
        if let stats {
            if stats.isEmpty {
                entries.append(.empty(more.archiveTopChatsEmpty))
            } else {
                entries.append(.header(more.archiveTopChatsHeader.uppercased()))
                for (index, item) in stats.enumerated() {
                    entries.append(.peer(Int32(index), item.peer, more.archiveTopChatsCount(item.messageCount, item.versionCount)))
                }
                entries.append(.info(more.archiveTopChatsInfo))
            }
        }
        let controllerState = ItemListControllerState(
            presentationData: ItemListPresentationData(presentationData),
            title: .text(more.archiveTopChats),
            leftNavigationButton: nil,
            rightNavigationButton: nil,
            backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back),
            animateChanges: false
        )
        let listState = ItemListNodeState(
            presentationData: ItemListPresentationData(presentationData),
            entries: entries,
            style: .blocks,
            emptyStateItem: stats == nil ? ItemListLoadingIndicatorEmptyStateItem(theme: presentationData.theme) : nil
        )
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    openPeerImpl = { [weak controller] peer in
        guard let navigationController = controller?.navigationController as? NavigationController else {
            return
        }
        context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(peer)))
    }
    return controller
}
