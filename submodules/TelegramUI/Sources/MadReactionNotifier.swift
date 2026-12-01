import Foundation
import UIKit
import UserNotifications
import SwiftSignalKit
import TelegramCore
import AccountContext
import TelegramPresentationData
import TelegramUIPreferences

final class MadReactionNotifier {
    private static var instances: [Int64: MadReactionNotifier] = [:]

    static func attach(context: AccountContext) {
        let key = context.account.peerId.toInt64()
        if let current = MadReactionNotifier.instances[key], current.context === context {
            return
        }
        MadReactionNotifier.instances[key] = MadReactionNotifier(context: context)
    }

    private let context: AccountContext
    private var disposable: Disposable?
    private var settings: EngineGlobalNotificationSettings.ReactionSettings?
    private var settingsDisposable: Disposable?
    private var recent: [String: Double] = [:]
    private var unseenReactionDisposables: [EnginePeer.Id: Disposable] = [:]
    private var peersWithUnseenReactions = Set<EnginePeer.Id>()

    private init(context: AccountContext) {
        self.context = context
        self.settingsDisposable = (context.engine.data.subscribe(TelegramEngine.EngineData.Item.NotificationSettings.Global())
        |> deliverOnMainQueue).start(next: { [weak self] settings in
            self?.settings = settings.reactionSettings
        })
        self.disposable = (context.account.stateManager.reactionNotifications
        |> deliverOnMainQueue).start(next: { [weak self] events in
            for event in events {
                self?.handle(author: EnginePeer(event.reactionAuthor), reaction: event.reaction, message: EngineMessage(event.message))
            }
        })
    }

    deinit {
        self.disposable?.dispose()
        self.settingsDisposable?.dispose()
        for disposable in self.unseenReactionDisposables.values {
            disposable.dispose()
        }
    }

    private func trackUnseenReactions(peerId: EnginePeer.Id) {
        if self.unseenReactionDisposables[peerId] != nil {
            return
        }
        self.unseenReactionDisposables[peerId] = (self.context.account.viewTracker.unseenPersonalMessagesAndReactionCount(peerId: peerId, threadId: nil)
        |> map { counts -> Bool in
            return counts.reactionCount > 0
        }
        |> distinctUntilChanged
        |> deliverOnMainQueue).start(next: { [weak self] hasUnseen in
            guard let self else {
                return
            }
            if hasUnseen {
                self.peersWithUnseenReactions.insert(peerId)
                return
            }
            guard self.peersWithUnseenReactions.remove(peerId) != nil else {
                return
            }
            self.unseenReactionDisposables.removeValue(forKey: peerId)?.dispose()
            let threadIdentifier = MadReactionNotifier.threadIdentifier(peerId: peerId)
            let center = UNUserNotificationCenter.current()
            center.getDeliveredNotifications { notifications in
                let identifiers = notifications.filter { $0.request.content.threadIdentifier == threadIdentifier }.map(\.request.identifier)
                if !identifiers.isEmpty {
                    center.removeDeliveredNotifications(withIdentifiers: identifiers)
                }
            }
        })
    }

    private static func threadIdentifier(peerId: EnginePeer.Id) -> String {
        return "mad-reaction-\(peerId.toInt64())"
    }

    private func handle(author: EnginePeer, reaction: MessageReaction.Reaction, message: EngineMessage) {
        guard let settings = self.settings, settings.messages != .nobody else {
            return
        }
        guard UIApplication.shared.applicationState != .active else {
            return
        }
        if author.id == self.context.account.peerId {
            return
        }
        let now = CFAbsoluteTimeGetCurrent()
        self.recent = self.recent.filter { now - $0.value < 60.0 }
        let key = "\(message.id.peerId.toInt64())-\(message.id.id)-\(author.id.toInt64())-\(reaction)"
        if self.recent[key] != nil {
            return
        }
        self.recent[key] = now
        if settings.messages == .contacts {
            let _ = (self.context.engine.data.get(TelegramEngine.EngineData.Item.Peer.IsContact(id: author.id))
            |> deliverOnMainQueue).start(next: { [weak self] isContact in
                if isContact {
                    self?.postChecked(author: author, reaction: reaction, message: message, settings: settings)
                }
            })
        } else {
            self.postChecked(author: author, reaction: reaction, message: message, settings: settings)
        }
    }

    private func postChecked(author: EnginePeer, reaction: MessageReaction.Reaction, message: EngineMessage, settings: EngineGlobalNotificationSettings.ReactionSettings) {
        let _ = (madIsInLockedSection(engine: self.context.engine, peerId: message.id.peerId)
        |> deliverOnMainQueue).start(next: { [weak self] hidden in
            self?.post(author: author, reaction: reaction, message: message, settings: settings, hidden: hidden)
        })
    }

    private func post(author: EnginePeer, reaction: MessageReaction.Reaction, message: EngineMessage, settings: EngineGlobalNotificationSettings.ReactionSettings, hidden: Bool) {
        let presentationData = self.context.sharedContext.currentPresentationData.with { $0 }
        let strings = presentationData.strings.localFeatures.more
        let reactionText: String
        switch reaction {
        case let .builtin(value):
            reactionText = value
        case .custom:
            reactionText = "⭐️"
        case .stars:
            reactionText = "⭐️"
        }
        let hasSpoiler = message.attributes.contains { attribute in
            return (attribute as? TextEntitiesMessageAttribute)?.entities.contains(where: { entity in
                if case .Spoiler = entity.type { return true }
                return false
            }) ?? false
        }
        let isLockedChat = MadChatLockSession.shared.isLockedChat(peerId: message.id.peerId.toInt64()) || hidden
        var text = message.text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "\n", with: " ")
        if text.count > 60 {
            text = String(text.prefix(60)) + "…"
        }
        if text.isEmpty || hasSpoiler || isLockedChat {
            text = strings.reactionNotificationMessage
        }
        let content = UNMutableNotificationContent()
        if settings.hideSender == .hide || hidden {
            content.title = strings.reactionNotificationTitle
        } else {
            var title = author.displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder)
            if message.id.peerId != author.id, let chat = message.peers[message.id.peerId] {
                title += " → " + EnginePeer(chat).displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder)
            }
            content.title = title
        }
        content.body = strings.reactionNotification(reactionText, text)
        content.sound = .default
        content.threadIdentifier = MadReactionNotifier.threadIdentifier(peerId: message.id.peerId)
        content.userInfo = ["madAgentNote": true, "peerId": message.id.peerId.toInt64()]
        let request = UNNotificationRequest(identifier: "mad-reaction-\(UUID().uuidString)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
        self.trackUnseenReactions(peerId: message.id.peerId)
    }
}
