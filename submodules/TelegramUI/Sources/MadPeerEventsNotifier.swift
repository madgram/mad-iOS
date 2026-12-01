import Foundation
import UserNotifications
import SwiftSignalKit
import TelegramCore
import AccountContext
import TelegramUIPreferences

final class MadPeerEventsNotifier {
    private static var instance: MadPeerEventsNotifier?

    static func attach(context: AccountContext) {
        if MadPeerEventsNotifier.instance == nil {
            MadPeerEventsNotifier.instance = MadPeerEventsNotifier(sharedContext: context.sharedContext)
        }
    }

    private weak var sharedContext: SharedAccountContext?
    private var disposable: Disposable?
    private var lastDeletion: (peerId: EnginePeer.Id, timestamp: Double)?

    private init(sharedContext: SharedAccountContext) {
        self.sharedContext = sharedContext
        self.disposable = (MadPeerMemory.shared.events
        |> deliverOnMainQueue).start(next: { [weak self] event in
            self?.handle(event)
        })
    }

    deinit {
        self.disposable?.dispose()
    }

    private func handle(_ event: MadPeerEvent) {
        guard let sharedContext = self.sharedContext else {
            return
        }
        let pack = sharedContext.currentPresentationData.with { $0 }.strings.localFeatures.more.pack
        let content = UNMutableNotificationContent()
        content.sound = .default
        let peerId: EnginePeer.Id
        switch event {
        case let .kicked(id, title):
            peerId = id
            content.title = "mad"
            content.body = pack.kickedFrom(title)
        case let .deleted(id, _, chatTitle, author, text, count):
            peerId = id
            let now = CFAbsoluteTimeGetCurrent()
            if let last = self.lastDeletion, last.peerId == id, now - last.timestamp < 3.0 {
                return
            }
            self.lastDeletion = (id, now)
            content.title = chatTitle.isEmpty ? "mad" : chatTitle
            if count > 1 {
                content.body = pack.deletedMany(author, count)
            } else {
                content.body = pack.deletedOne(author, text.isEmpty ? pack.notifyText : String(text.prefix(300)))
            }
        case let .edited(id, _, chatTitle, author, oldText, newText):
            peerId = id
            content.title = chatTitle.isEmpty ? "mad" : chatTitle
            content.body = pack.editedOne(author, String(oldText.prefix(200)), String(newText.prefix(200)))
        }
        if MadChatLockSession.shared.isLockedChat(peerId: peerId.toInt64()) {
            return
        }
        content.threadIdentifier = "mad-events-\(peerId.toInt64())"
        content.userInfo = ["madAgentNote": true, "peerId": peerId.toInt64()]
        let _ = (sharedContext.activeAccountContexts
        |> take(1)
        |> mapToSignal { contexts -> Signal<Bool, NoError> in
            guard let primary = contexts.primary else {
                return .single(false)
            }
            return madIsInLockedSection(engine: primary.engine, peerId: peerId)
        }
        |> deliverOnMainQueue).start(next: { hidden in
            if hidden {
                return
            }
            let request = UNNotificationRequest(identifier: "mad-events-\(UUID().uuidString)", content: content, trigger: nil)
            UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
        })
    }
}
