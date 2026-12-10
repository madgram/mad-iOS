import Foundation
import Postbox
import SwiftSignalKit

public struct MadPeerHistoryEntry: Codable, Equatable {
    public enum Kind: Int32, Codable {
        case name
        case username
        case photo
        case bio
    }

    public let date: Int32
    public let kind: Kind
    public let value: String
}

public enum MadPeerEvent {
    case kicked(peerId: PeerId, title: String)
    case deleted(peerId: PeerId, messageId: MessageId, chatTitle: String, author: String, text: String, count: Int)
    case edited(peerId: PeerId, messageId: MessageId, chatTitle: String, author: String, oldText: String, newText: String)
}

private struct MadPeerMemoryState: Codable {
    var deletedNames: [Int64: String] = [:]
    var history: [Int64: [MadPeerHistoryEntry]] = [:]
}

public final class MadPeerMemory {
    public static let shared = MadPeerMemory()

    private let lock = NSLock()
    private let queue = Queue()
    private var state = MadPeerMemoryState()
    private var loaded = false
    private var saveScheduled = false
    private let eventsPipe = ValuePipe<MadPeerEvent>()

    public var events: Signal<MadPeerEvent, NoError> {
        return self.eventsPipe.signal()
    }

    private var fileURL: URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let _ = try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("mad-peer-memory.json")
    }

    private func loadIfNeeded() {
        if self.loaded {
            return
        }
        self.loaded = true
        if let data = try? Data(contentsOf: self.fileURL), let value = try? JSONDecoder().decode(MadPeerMemoryState.self, from: data) {
            self.state = value
        }
    }

    private func scheduleSave() {
        if self.saveScheduled {
            return
        }
        self.saveScheduled = true
        self.queue.after(2.0, { [weak self] in
            guard let self else {
                return
            }
            self.lock.lock()
            self.saveScheduled = false
            let state = self.state
            self.lock.unlock()
            if let data = try? JSONEncoder().encode(state) {
                let _ = try? data.write(to: self.fileURL, options: .atomic)
            }
        })
    }

    public func deletedName(peerId: PeerId) -> String? {
        guard MadCoreFlags.rememberDeletedNames else {
            return nil
        }
        self.lock.lock()
        defer {
            self.lock.unlock()
        }
        self.loadIfNeeded()
        return self.state.deletedNames[peerId.toInt64()]
    }

    public func history(peerId: PeerId) -> [MadPeerHistoryEntry] {
        self.lock.lock()
        defer {
            self.lock.unlock()
        }
        self.loadIfNeeded()
        return self.state.history[peerId.toInt64()] ?? []
    }

    public func clearHistory() {
        self.lock.lock()
        self.loadIfNeeded()
        self.state.history.removeAll()
        self.lock.unlock()
        self.scheduleSave()
    }

    private func append(_ peerId: PeerId, kind: MadPeerHistoryEntry.Kind, value: String) {
        let key = peerId.toInt64()
        var entries = self.state.history[key] ?? []
        if let last = entries.last, last.kind == kind, last.value == value {
            return
        }
        entries.append(MadPeerHistoryEntry(date: Int32(Date().timeIntervalSince1970), kind: kind, value: value))
        if entries.count > 30 {
            entries.removeFirst(entries.count - 30)
        }
        self.state.history[key] = entries
    }

    func observe(previous: Peer?, updated: Peer) {
        let rememberDeleted = MadCoreFlags.rememberDeletedNames
        let rememberChanges = MadCoreFlags.rememberPeerChanges
        let notifyKicked = MadCoreFlags.notifyKicked
        guard rememberDeleted || rememberChanges || notifyKicked, let previous else {
            return
        }
        var changed = false
        self.lock.lock()
        self.loadIfNeeded()
        if let previousUser = previous as? TelegramUser, let updatedUser = updated as? TelegramUser {
            let previousName = [previousUser.firstName, previousUser.lastName].compactMap { $0 }.joined(separator: " ")
            let updatedName = [updatedUser.firstName, updatedUser.lastName].compactMap { $0 }.joined(separator: " ")
            if rememberDeleted, !previousName.isEmpty, updatedName.isEmpty {
                var value = previousName
                if let username = previousUser.addressName {
                    value += " (@\(username))"
                }
                self.state.deletedNames[updated.id.toInt64()] = value
                changed = true
            }
            if rememberChanges, !previousName.isEmpty, !updatedName.isEmpty {
                if previousName != updatedName {
                    self.append(updated.id, kind: .name, value: previousName)
                    changed = true
                }
                if let previousUsername = previousUser.addressName, previousUsername != updatedUser.addressName {
                    self.append(updated.id, kind: .username, value: "@" + previousUsername)
                    changed = true
                }
                if let previousPhoto = previousUser.photo.first?.resource.id, let updatedPhoto = updatedUser.photo.first?.resource.id, previousPhoto != updatedPhoto {
                    self.append(updated.id, kind: .photo, value: "")
                    changed = true
                }
            }
        } else if rememberChanges, let previousChannel = previous as? TelegramChannel, let updatedChannel = updated as? TelegramChannel {
            if !previousChannel.title.isEmpty, previousChannel.title != updatedChannel.title {
                self.append(updated.id, kind: .name, value: previousChannel.title)
                changed = true
            }
            if let previousUsername = previousChannel.addressName, previousUsername != updatedChannel.addressName {
                self.append(updated.id, kind: .username, value: "@" + previousUsername)
                changed = true
            }
        }
        self.lock.unlock()
        if changed {
            self.scheduleSave()
        }
        if notifyKicked {
            if let previousChannel = previous as? TelegramChannel, let updatedChannel = updated as? TelegramChannel, previousChannel.participationStatus == .member, updatedChannel.participationStatus == .kicked {
                self.eventsPipe.putNext(.kicked(peerId: updated.id, title: updatedChannel.title))
            } else if let previousGroup = previous as? TelegramGroup, let updatedGroup = updated as? TelegramGroup, previousGroup.membership == .Member, updatedGroup.membership == .Removed, !updatedGroup.flags.contains(.deactivated), updatedGroup.migrationReference == nil {
                self.eventsPipe.putNext(.kicked(peerId: updated.id, title: updatedGroup.title))
            }
        }
    }

    func observeBio(peerId: PeerId, previous: String?, updated: String?) {
        guard MadCoreFlags.rememberPeerChanges, let previous, !previous.isEmpty, previous != updated else {
            return
        }
        self.lock.lock()
        self.loadIfNeeded()
        self.append(peerId, kind: .bio, value: previous)
        self.lock.unlock()
        self.scheduleSave()
    }

    private static func title(_ peer: Peer?) -> String {
        if let user = peer as? TelegramUser {
            return [user.firstName, user.lastName].compactMap { $0 }.joined(separator: " ")
        } else if let channel = peer as? TelegramChannel {
            return channel.title
        } else if let group = peer as? TelegramGroup {
            return group.title
        }
        return ""
    }

    private static func isOwnOrAutomatic(_ message: Message, accountPeerId: PeerId) -> Bool {
        if !message.flags.contains(.Incoming) || message.author?.id == accountPeerId || message.id.peerId == accountPeerId {
            return true
        }
        if message.id.peerId.namespace == Namespaces.Peer.SecretChat {
            return true
        }
        return message.attributes.contains(where: { $0 is AutoremoveTimeoutMessageAttribute || $0 is AutoclearTimeoutMessageAttribute })
    }

    private static func isOutsideChat(_ peer: Peer?) -> Bool {
        if let channel = peer as? TelegramChannel, !channel.isMonoForum {
            if case .member = channel.participationStatus {
                return false
            }
            return true
        }
        if let group = peer as? TelegramGroup {
            if case .Member = group.membership {
                return false
            }
            return true
        }
        return false
    }

    func observeDeletion(transaction: Transaction, accountPeerId: PeerId, ids: [MessageId]) {
        guard MadCoreFlags.notifyDeletions, !ids.isEmpty else {
            return
        }
        let allMessages = ids.compactMap { transaction.getMessage($0) }
        if allMessages.contains(where: { !$0.flags.contains(.Incoming) }) {
            return
        }
        let messages = allMessages.filter { message in
            return !MadPeerMemory.isOwnOrAutomatic(message, accountPeerId: accountPeerId) && !message.media.contains(where: { $0 is TelegramMediaAction })
        }
        guard let first = messages.first, !MadPeerMemory.isOutsideChat(transaction.getPeer(first.id.peerId)) else {
            return
        }
        let chatTitle = MadPeerMemory.title(transaction.getPeer(first.id.peerId))
        let author = MadPeerMemory.title(first.author)
        self.eventsPipe.putNext(.deleted(peerId: first.id.peerId, messageId: first.id, chatTitle: chatTitle, author: author, text: first.text, count: messages.count))
    }

    func observeEdit(previous: Message?, accountPeerId: PeerId, updatedText: String) {
        guard MadCoreFlags.notifyEdits, let previous, !MadPeerMemory.isOwnOrAutomatic(previous, accountPeerId: accountPeerId), !MadPeerMemory.isOutsideChat(previous.peers[previous.id.peerId]), !previous.text.isEmpty, previous.text != updatedText else {
            return
        }
        let chatTitle = MadPeerMemory.title(previous.peers[previous.id.peerId])
        let author = MadPeerMemory.title(previous.author)
        self.eventsPipe.putNext(.edited(peerId: previous.id.peerId, messageId: previous.id, chatTitle: chatTitle, author: author, oldText: previous.text, newText: updatedText))
    }
}
