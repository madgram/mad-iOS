import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramUIPreferences
import TextFormat
import UndoUI
import AccountContext
import ChatControllerInteraction
import ChatMessageItemView
import ChatSwipeToReplyRecognizer
import Pasteboard

enum MadMessageGesture: Int32 {
    case reaction = 0
    case reply = 1
    case copy = 2
    case translate = 3
    case favorite = 4
    case menu = 5
    case nothing = 6
    case edit = 7
    case forward = 8
}

extension ChatControllerImpl {
    func madDoubleTapAction(for message: EngineRawMessage) -> MadMessageGesture {
        let settings = InterfaceTuningSettingsStore.shared.cached
        let raw = message.flags.contains(.Incoming) ? settings.doubleTapIncoming : settings.doubleTapOutgoing
        return MadMessageGesture(rawValue: raw) ?? .reaction
    }

    func madConfigureGestures(_ controllerInteraction: ChatControllerInteraction) {
        ChatSwipeToReplyRecognizer.madAllowsRightSwipe = {
            return InterfaceTuningSettingsStore.shared.cached.swipeRight != MadMessageGesture.nothing.rawValue
        }
        controllerInteraction.madSwipeAction = { [weak self] message, isRight in
            guard let self else {
                return false
            }
            let settings = InterfaceTuningSettingsStore.shared.cached
            let gesture = MadMessageGesture(rawValue: isRight ? settings.swipeRight : settings.swipeLeft) ?? .reply
            if gesture == .reply {
                return false
            }
            return self.madPerformMessageGesture(gesture, message: message)
        }
    }

    func madPerformMessageGesture(_ gesture: MadMessageGesture, message: EngineRawMessage) -> Bool {
        let isCopyProtected = self.presentationInterfaceState.copyProtectionEnabled || message.isCopyProtected()
        switch gesture {
        case .reaction:
            return false
        case .nothing:
            return true
        case .reply:
            self.controllerInteraction?.setupReply(message.id)
            return true
        case .copy:
            if isCopyProtected || message.text.isEmpty {
                return true
            }
            storeMessageTextInPasteboard(message.text, entities: message.textEntitiesAttribute?.entities)
            self.present(UndoOverlayController(presentationData: self.presentationData, content: .copy(text: self.presentationData.strings.Conversation_TextCopied), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), in: .current)
            return true
        case .translate:
            if message.text.isEmpty {
                return true
            }
            self.controllerInteraction?.performTextSelectionAction(message, !isCopyProtected, NSAttributedString(string: message.text), message.textEntitiesAttribute?.entities, .translate)
            return true
        case .favorite:
            if isCopyProtected {
                return true
            }
            let _ = enqueueMessages(account: self.context.account, peerId: self.context.account.peerId, messages: [.forward(source: message.id, threadId: nil, grouping: .auto, attributes: [], correlationId: nil)]).startStandalone()
            self.present(UndoOverlayController(presentationData: self.presentationData, content: .info(title: nil, text: self.presentationData.strings.localFeatures.more.pack.savedToFavorites, timeout: nil, customUndoText: nil), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), in: .current)
            return true
        case .menu:
            self.chatDisplayNode.historyNode.forEachItemNode { itemNode in
                guard let itemNode = itemNode as? ChatMessageItemView, let item = itemNode.item, item.message.id == message.id else {
                    return
                }
                itemNode.openMessageContextMenu()
            }
            return true
        case .edit:
            if message.flags.contains(.Incoming) {
                return false
            }
            self.interfaceInteraction?.setupEditMessage(message.id, { _ in })
            return true
        case .forward:
            if isCopyProtected {
                return true
            }
            self.forwardMessages(messageIds: [message.id])
            return true
        }
    }
}
