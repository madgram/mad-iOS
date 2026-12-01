import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext
import PeerInfoPaneNode
import UndoUI

public struct MadProfileViewer {
    public let title: String
    public let peerId: EnginePeer.Id?
    public let isContact: Bool
    public let privacy: AccountPrivacySettings

    public init(title: String, peerId: EnginePeer.Id?, isContact: Bool, privacy: AccountPrivacySettings) {
        self.title = title
        self.peerId = peerId
        self.isContact = isContact
        self.privacy = privacy
    }

    func canSee(_ settings: SelectivePrivacySettings) -> Bool {
        switch settings {
        case let .enableEveryone(disableFor):
            return self.peerId.flatMap { disableFor[$0] } == nil
        case let .enableContacts(enableFor, disableFor, _, _):
            if let peerId = self.peerId {
                if disableFor[peerId] != nil {
                    return false
                }
                if enableFor[peerId] != nil {
                    return true
                }
            }
            return self.isContact
        case let .disableEveryone(enableFor, _, _, _):
            return self.peerId.flatMap { enableFor[$0] } != nil
        }
    }
}

public func madMakeProfilePreview(context: AccountContext, viewer: MadProfileViewer) -> ViewController {
    let controller = PeerInfoScreenImpl(context: context, updatedPresentationData: nil, peerId: context.account.peerId, avatarInitiallyExpanded: false, isOpenedFromChat: false, reactionSourceMessageId: nil, callMessages: [], isMyProfile: true)
    controller.madViewer = viewer
    return controller
}

extension PeerInfoScreenNode {
    func madViewerPeer(_ peer: EnginePeer?) -> EnginePeer? {
        guard let viewer = self.controller?.madViewer, let peer, case let .user(user) = peer else {
            return peer
        }
        var updated = user
        if !viewer.canSee(viewer.privacy.profilePhoto) {
            var fallback: [TelegramMediaImageRepresentation] = []
            if case let .known(photo) = (self.data?.cachedData as? CachedUserData)?.fallbackPhoto, let photo {
                fallback = photo.representations
            }
            updated = updated.withUpdatedPhoto(fallback)
        }
        if !viewer.canSee(viewer.privacy.phoneNumber) {
            updated = updated.withUpdatedPhone(nil)
        }
        return .user(updated)
    }

    func madViewerStatus(_ status: PeerInfoStatusData?) -> PeerInfoStatusData? {
        guard let viewer = self.controller?.madViewer else {
            return status
        }
        if !viewer.canSee(viewer.privacy.presence) {
            return PeerInfoStatusData(text: self.presentationData.strings.LastSeen_Lately, isActivity: false, key: nil)
        }
        return status
    }

    func madViewerFilteredItems(_ items: [(AnyHashable, [PeerInfoScreenItem])]) -> [(AnyHashable, [PeerInfoScreenItem])] {
        guard let viewer = self.controller?.madViewer else {
            return items
        }
        var hidden = Set<AnyHashable>()
        if !viewer.canSee(viewer.privacy.phoneNumber) {
            hidden.insert(AnyHashable(3000))
        }
        if !viewer.canSee(viewer.privacy.birthday) {
            hidden.insert(AnyHashable(3002))
        }
        if !viewer.canSee(viewer.privacy.bio) {
            hidden.insert(AnyHashable(3003))
        }
        return items.map { section, sectionItems in
            return (section, sectionItems.filter { !hidden.contains($0.id) })
        }
    }

    func madPresentViewerBanner() {
        guard let controller = self.controller, let viewer = controller.madViewer else {
            return
        }
        let pack = self.presentationData.strings.localFeatures.more.pack
        controller.present(UndoOverlayController(presentationData: self.presentationData, content: .info(title: nil, text: pack.howSeeMeAs(viewer.title) + ". " + pack.howSeeMePreviewHint, timeout: 6.0, customUndoText: nil), elevatedLayout: false, action: { _ in return false }), in: .current)
    }
}
