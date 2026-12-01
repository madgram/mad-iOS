import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramStringFormatting
import UndoUI
import AccountContext

extension ChatControllerImpl {
    func madCopySelectedMessagesAsText() {
        guard let selectedIds = self.presentationInterfaceState.interfaceState.selectionState?.selectedIds, !selectedIds.isEmpty else {
            return
        }
        let _ = (self.context.engine.data.get(EngineDataMap(
            selectedIds.map(TelegramEngine.EngineData.Item.Messages.Message.init)
        ))
        |> map { messages -> [EngineMessage] in
            return messages.values.compactMap { $0 }.sorted(by: { $0.index < $1.index })
        }
        |> deliverOnMainQueue).startStandalone(next: { [weak self] messages in
            guard let self, !messages.isEmpty else {
                return
            }
            if messages.contains(where: { $0._asMessage().isCopyProtected() }) || self.presentationInterfaceState.copyProtectionEnabled {
                return
            }
            let presentationData = self.presentationData
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            formatter.timeStyle = .short
            formatter.locale = Locale(identifier: presentationData.strings.baseLanguageCode)
            var parts: [String] = []
            for message in messages {
                var name = ""
                if let author = message.author {
                    name = author.displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder)
                }
                let date = formatter.string(from: Date(timeIntervalSince1970: Double(message.timestamp)))
                let body: String
                if !message.text.isEmpty {
                    body = message.text
                } else {
                    body = "[" + descriptionStringForMessage(contentSettings: self.context.currentContentSettings.with { $0 }, message: message, strings: presentationData.strings, nameDisplayOrder: presentationData.nameDisplayOrder, dateTimeFormat: presentationData.dateTimeFormat, accountPeerId: self.context.account.peerId).0.string + "]"
                }
                parts.append(name.isEmpty ? "[\(date)]\n\(body)" : "\(name), [\(date)]\n\(body)")
            }
            UIPasteboard.general.string = parts.joined(separator: "\n\n")
            self.updateChatPresentationInterfaceState(animated: true, interactive: true, { $0.updatedInterfaceState({ $0.withoutSelectionState() }) })
            self.present(UndoOverlayController(presentationData: presentationData, content: .copy(text: presentationData.strings.localFeatures.more.pack.copiedMessages(messages.count)), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), in: .current)
        })
    }

    func madSelectAllMessages(from authorId: EnginePeer.Id) {
        var ids: [EngineMessage.Id] = []
        self.chatDisplayNode.historyNode.forEachMessageInCurrentHistoryView { message in
            if message.author?.id == authorId, Namespaces.Message.allNonRegular.contains(message.id.namespace) == false {
                ids.append(message.id)
            }
            return true
        }
        guard !ids.isEmpty else {
            return
        }
        self.interfaceInteraction?.beginMessageSelection(ids, { _ in })
    }
}
