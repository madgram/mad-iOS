import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import AccountContext

private enum MadStreamerEntry: ItemListNodeEntry {
    case master(String, Bool)
    case header(Int32, Int32, String)
    case check(Int32, Int32, String, Bool, MadSubToggle)
    case mode(Int32, String, Bool, Bool)
    case info(String)

    var section: ItemListSectionId {
        switch self {
        case .master:
            return 0
        case let .header(_, section, _), let .check(_, section, _, _, _):
            return section
        case .mode, .info:
            return 3
        }
    }

    var stableId: Int32 {
        switch self {
        case .master:
            return 0
        case let .header(id, _, _), let .check(id, _, _, _, _), let .mode(id, _, _, _):
            return id
        case .info:
            return 1000
        }
    }

    static func <(lhs: MadStreamerEntry, rhs: MadStreamerEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    static func ==(lhs: MadStreamerEntry, rhs: MadStreamerEntry) -> Bool {
        switch (lhs, rhs) {
        case let (.master(a, b), .master(c, d)):
            return a == c && b == d
        case let (.header(a, b, c), .header(d, e, f)):
            return a == d && b == e && c == f
        case let (.check(a, b, c, d, e), .check(f, g, h, i, j)):
            return a == f && b == g && c == h && d == i && e == j
        case let (.mode(a, b, c, d), .mode(e, f, g, h)):
            return a == e && b == f && c == g && d == h
        case let (.info(a), .info(b)):
            return a == b
        default:
            return false
        }
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let update: (@escaping (inout InterfaceTuningSettings) -> Void) -> Void = { f in
            InterfaceTuningSettingsStore.shared.update { current in
                var current = current
                f(&current)
                return current
            }
        }
        switch self {
        case let .master(title, value):
            return ItemListSwitchItem(presentationData: presentationData, title: title, value: value, sectionId: self.section, style: .blocks, updated: { value in
                update { $0.streamerMode = value }
            })
        case let .header(_, _, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .check(_, _, title, value, toggle):
            return ItemListCheckboxItem(presentationData: presentationData, title: title, style: .left, checked: value, zeroSeparatorInsets: false, sectionId: self.section, action: {
                update { $0.subToggles[toggle.rawValue] = !value }
            })
        case let .mode(_, title, value, isBlur):
            return ItemListCheckboxItem(presentationData: presentationData, title: title, style: .left, checked: value, zeroSeparatorInsets: false, sectionId: self.section, action: {
                update { $0.streamerBlur = isBlur }
            })
        case let .info(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

func madStreamerController(context: AccountContext) -> ViewController {
    let signal = combineLatest(context.sharedContext.presentationData, interfaceTuningSettingsSignal())
    |> map { presentationData, settings -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let pack = presentationData.strings.localFeatures.more.pack
        var entries: [MadStreamerEntry] = [.master(pack.streamerMode, settings.streamerMode)]
        if settings.streamerMode {
            entries.append(.header(10, 1, pack.streamerWhatSection.uppercased()))
            let what: [(String, MadSubToggle)] = [(pack.streamerLockedChats, .streamerLockedChats), (pack.streamerDeleted, .streamerDeleted), (pack.streamerChatPreviews, .streamerChatPreviews), (pack.streamerBanners, .streamerBanners), (pack.streamerWholeScreen, .streamerWholeScreen)]
            for (index, item) in what.enumerated() {
                entries.append(.check(11 + Int32(index), 1, item.0, settings.sub(item.1), item.1))
            }
            entries.append(.header(20, 2, pack.streamerWhenSection.uppercased()))
            let when: [(String, MadSubToggle)] = [(pack.streamerRecording, .streamerRecording), (pack.streamerAirPlay, .streamerAirPlay)]
            for (index, item) in when.enumerated() {
                entries.append(.check(21 + Int32(index), 2, item.0, settings.sub(item.1), item.1))
            }
            entries.append(.header(29, 3, pack.streamerHowSection.uppercased()))
            entries.append(.mode(30, pack.streamerRecordingOnly, !settings.streamerBlur, false))
            entries.append(.mode(31, pack.streamerBlurAll, settings.streamerBlur, true))
        }
        entries.append(.info(pack.streamerInfo))
        return (
            ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(pack.streamerMode), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back), animateChanges: true),
            (ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks), 0)
        )
    }
    return ItemListController(context: context, state: signal)
}
