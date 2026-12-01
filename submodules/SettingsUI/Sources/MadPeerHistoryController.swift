import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import ItemListUI
import AccountContext

private enum MadPeerHistoryEntryItem: ItemListNodeEntry {
    case entry(Int32, String, String)
    case empty(String)
    case info(String)

    var section: ItemListSectionId {
        return 0
    }

    var stableId: Int32 {
        switch self {
        case let .entry(index, _, _):
            return 10 + index
        case .empty:
            return 1
        case .info:
            return 100000
        }
    }

    static func <(lhs: MadPeerHistoryEntryItem, rhs: MadPeerHistoryEntryItem) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    static func ==(lhs: MadPeerHistoryEntryItem, rhs: MadPeerHistoryEntryItem) -> Bool {
        switch (lhs, rhs) {
        case let (.entry(a, b, c), .entry(d, e, f)):
            return a == d && b == e && c == f
        case let (.empty(a), .empty(b)), let (.info(a), .info(b)):
            return a == b
        default:
            return false
        }
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        switch self {
        case let .entry(_, title, label):
            return ItemListDisclosureItem(presentationData: presentationData, title: title, label: label, sectionId: self.section, style: .blocks, disclosureStyle: .none, action: nil)
        case let .empty(text), let .info(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

public func madPeerHistoryController(context: AccountContext, peerId: EnginePeer.Id) -> ViewController {
    let signal = context.sharedContext.presentationData
    |> map { presentationData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let pack = presentationData.strings.localFeatures.more.pack
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: presentationData.strings.baseLanguageCode)
        var entries: [MadPeerHistoryEntryItem] = []
        for (index, item) in MadPeerMemory.shared.history(peerId: peerId).reversed().enumerated() {
            let kind: String
            switch item.kind {
            case .name:
                kind = pack.historyName
            case .username:
                kind = pack.historyUsername
            case .photo:
                kind = pack.historyPhoto
            case .bio:
                kind = pack.historyBio
            }
            let title = item.value.isEmpty ? kind : "\(kind): \(item.value)"
            entries.append(.entry(Int32(index), title, formatter.string(from: Date(timeIntervalSince1970: Double(item.date)))))
        }
        if entries.isEmpty {
            entries.append(.empty(pack.historyEmpty))
        }
        entries.append(.info(pack.historyInfo))
        return (
            ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(pack.history), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back), animateChanges: false),
            (ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks), 0)
        )
    }
    return ItemListController(context: context, state: signal)
}
