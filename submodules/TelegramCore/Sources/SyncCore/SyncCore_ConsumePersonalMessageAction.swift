import Foundation
import Postbox

public final class ConsumePersonalMessageAction: PendingMessageActionData {
    public let ghostHeld: Bool
    
    public init(ghostHeld: Bool = false) {
        self.ghostHeld = ghostHeld
    }
    
    public init(decoder: PostboxDecoder) {
        self.ghostHeld = decoder.decodeInt32ForKey("gh", orElse: 0) != 0
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.ghostHeld ? 1 : 0, forKey: "gh")
    }
    
    public func isEqual(to: PendingMessageActionData) -> Bool {
        if let other = to as? ConsumePersonalMessageAction {
            return self.ghostHeld == other.ghostHeld
        } else {
            return false
        }
    }
}

public final class ReadReactionAction: PendingMessageActionData {
    public let ghostHeld: Bool
    
    public init(ghostHeld: Bool = false) {
        self.ghostHeld = ghostHeld
    }
    
    public init(decoder: PostboxDecoder) {
        self.ghostHeld = decoder.decodeInt32ForKey("gh", orElse: 0) != 0
    }
    
    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.ghostHeld ? 1 : 0, forKey: "gh")
    }
    
    public func isEqual(to: PendingMessageActionData) -> Bool {
        if let other = to as? ReadReactionAction {
            return self.ghostHeld == other.ghostHeld
        } else {
            return false
        }
    }
}
