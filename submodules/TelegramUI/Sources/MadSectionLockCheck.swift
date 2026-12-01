import Foundation
import SwiftSignalKit
import TelegramCore
import MadLockUI

func madIsInLockedSection(engine: TelegramEngine, peerId: EnginePeer.Id) -> Signal<Bool, NoError> {
    if peerId.namespace == Namespaces.Peer.SecretChat && MadLock.isSectionLocked(.lockSecretChats) {
        return .single(true)
    }
    guard MadLock.isSectionLocked(.lockArchive) else {
        return .single(false)
    }
    return engine.data.get(TelegramEngine.EngineData.Item.Messages.ChatListGroup(id: peerId))
    |> map { group -> Bool in
        if case .archive? = group {
            return true
        }
        return false
    }
}
