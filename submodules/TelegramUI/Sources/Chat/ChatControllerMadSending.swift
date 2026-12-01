import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import AccountContext
import PromptUI
import TextFormat
import ChatInterfaceState
import TelegramUIPreferences

var madLongTextBypassed = false
var madRenameBypassed = false

private func madRenamableFile(_ message: EnqueueMessage) -> TelegramMediaFile? {
    guard case let .message(_, _, _, mediaReference, _, _, _, _, _, _) = message, let file = mediaReference?.media as? TelegramMediaFile, file.fileId.namespace == Namespaces.Media.LocalFile, file.fileName != nil else {
        return nil
    }
    if file.isVoice || file.isInstantVideo || file.isSticker || file.isAnimatedSticker || file.isVideoSticker || file.isAnimated {
        return nil
    }
    if file.attributes.contains(where: { if case .Video = $0 { return true } else { return false } }) {
        return nil
    }
    return file
}

private func madRenamed(_ message: EnqueueMessage, file: TelegramMediaFile, name: String) -> EnqueueMessage {
    guard case let .message(text, attributes, inlineStickers, _, threadId, replyToMessageId, replyToStoryId, localGroupingKey, correlationId, bubbleUpEmojiOrStickersets) = message else {
        return message
    }
    var fileAttributes = file.attributes.filter { if case .FileName = $0 { return false } else { return true } }
    fileAttributes.append(.FileName(fileName: name))
    let updatedFile = file.withUpdatedAttributes(fileAttributes)
    return .message(text: text, attributes: attributes, inlineStickers: inlineStickers, mediaReference: .standalone(media: updatedFile), threadId: threadId, replyToMessageId: replyToMessageId, replyToStoryId: replyToStoryId, localGroupingKey: localGroupingKey, correlationId: correlationId, bubbleUpEmojiOrStickersets: bubbleUpEmojiOrStickersets)
}

func madSanitizedFileName(_ value: String, original: String) -> String {
    var name = value.trimmingCharacters(in: .whitespacesAndNewlines)
    name = name.replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: ":", with: "_")
    if name.isEmpty || name == "." || name == ".." {
        return original
    }
    let originalExtension = (original as NSString).pathExtension
    if !originalExtension.isEmpty && (name as NSString).pathExtension.lowercased() != originalExtension.lowercased() {
        name += "." + originalExtension
    }
    return name
}

extension ChatControllerImpl {
    func madRenameFilesIfNeeded(_ messages: [EnqueueMessage], send: @escaping ([EnqueueMessage]) -> Void) -> Bool {
        guard !madRenameBypassed, InterfaceTuningSettingsStore.shared.cached.renameFilesBeforeSending else {
            return false
        }
        let indices = messages.indices.filter { madRenamableFile(messages[$0]) != nil }
        guard !indices.isEmpty else {
            return false
        }
        var result = messages
        func next(_ position: Int) {
            guard position < indices.count else {
                send(result)
                return
            }
            let index = indices[position]
            guard let file = madRenamableFile(result[index]), let fileName = file.fileName else {
                next(position + 1)
                return
            }
            self.madPresentFileRename(fileName: fileName, completion: { name in
                if name != fileName {
                    result[index] = madRenamed(result[index], file: file, name: name)
                }
                next(position + 1)
            })
        }
        next(0)
        return true
    }

    func madPresentFileRename(fileName: String, completion: @escaping (String) -> Void) {
        let pack = self.presentationData.strings.localFeatures.more.pack
        let controller = promptController(context: self.context, text: pack.renameFileTitle, titleFont: .bold, subtitle: pack.renameFileSubtitle, value: fileName, placeholder: fileName, characterLimit: 255, apply: { value in
            guard let value else {
                completion(fileName)
                return
            }
            completion(madSanitizedFileName(value, original: fileName))
        })
        self.present(controller, in: .window(.root))
    }

    func madSendLongTextAsFile(_ text: String) {
        let fileName = "message-\(Int(Date().timeIntervalSince1970)).txt"
        let path = NSTemporaryDirectory() + "mad-long-text-\(Int64.random(in: 1 ... Int64.max)).txt"
        guard let data = text.data(using: .utf8), (try? data.write(to: URL(fileURLWithPath: path))) != nil else {
            return
        }
        let resource = LocalFileReferenceMediaResource(localFilePath: path, randomId: Int64.random(in: Int64.min ... Int64.max), isUniquelyReferencedTemporaryFile: true, size: Int64(data.count))
        let file = TelegramMediaFile(fileId: EngineMedia.Id(namespace: Namespaces.Media.LocalFile, id: Int64.random(in: Int64.min ... Int64.max)), partialReference: nil, resource: resource, previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil, mimeType: "text/plain", size: Int64(data.count), attributes: [.FileName(fileName: fileName)], alternativeRepresentations: [])
        let replyMessageSubject = self.presentationInterfaceState.interfaceState.replyMessageSubject
        let message: EnqueueMessage = .message(text: "", attributes: [], inlineStickers: [:], mediaReference: .standalone(media: file), threadId: self.chatLocation.threadId, replyToMessageId: replyMessageSubject?.subjectModel, replyToStoryId: nil, localGroupingKey: nil, correlationId: nil, bubbleUpEmojiOrStickersets: [])
        self.chatDisplayNode.setupSendActionOnViewUpdate({ [weak self] in
            guard let self else {
                return
            }
            self.chatDisplayNode.collapseInput()
            self.updateChatPresentationInterfaceState(animated: true, interactive: false, {
                $0.updatedInterfaceState { $0.withUpdatedReplyMessageSubject(nil).withUpdatedComposeInputState(ChatTextInputState(inputText: NSAttributedString())) }
            })
        }, nil)
        self.sendMessages([message])
    }
}
