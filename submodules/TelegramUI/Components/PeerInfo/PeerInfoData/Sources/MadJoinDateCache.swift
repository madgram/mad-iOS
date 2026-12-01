import Foundation
import TelegramCore

public final class MadJoinDateCache {
    public struct Entry {
        public let groupTitle: String
        public let date: Int32

        public init(groupTitle: String, date: Int32) {
            self.groupTitle = groupTitle
            self.date = date
        }
    }

    public static let shared = MadJoinDateCache()

    private let lock = NSLock()
    private var entries: [EnginePeer.Id: Entry] = [:]

    public func set(userId: EnginePeer.Id, entry: Entry) {
        self.lock.lock()
        self.entries[userId] = entry
        self.lock.unlock()
    }

    public func remove(userId: EnginePeer.Id) {
        self.lock.lock()
        self.entries.removeValue(forKey: userId)
        self.lock.unlock()
    }

    public func entry(userId: EnginePeer.Id) -> Entry? {
        self.lock.lock()
        defer {
            self.lock.unlock()
        }
        return self.entries[userId]
    }
}
