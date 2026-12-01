import Foundation
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences

enum MadServiceKind {
    case joins
    case pins
    case photos
    case other
    case never
}

func madServiceKind(_ action: TelegramMediaActionType) -> MadServiceKind {
    switch action {
    case .addedMembers, .removedMembers, .joinedByLink, .joinedByRequest, .joinedChannel, .peerJoined, .joinedViaCommunity:
        return .joins
    case .pinnedMessageUpdated:
        return .pins
    case .photoUpdated, .titleUpdated, .setChatTheme, .setChatWallpaper, .setSameChatWallpaper:
        return .photos
    case .messageAutoremoveTimeoutUpdated, .gameScore, .topicCreated, .topicEdited, .boostsApplied, .historyScreenshot, .todoCompletions, .todoAppendTasks, .pollOptionAppended, .pollOptionDeleted, .geoProximityReached:
        return .other
    default:
        return .never
    }
}

func madServiceMessageHidden(_ message: EngineRawMessage, settings: InterfaceTuningSettings) -> Bool {
    guard settings.hideServiceMessages, let action = message.media.first(where: { $0 is TelegramMediaAction }) as? TelegramMediaAction else {
        return false
    }
    switch madServiceKind(action.action) {
    case .joins:
        return settings.sub(.serviceJoins)
    case .pins:
        return settings.sub(.servicePins)
    case .photos:
        return settings.sub(.servicePhotos)
    case .other:
        return settings.sub(.serviceOther)
    case .never:
        return false
    }
}

private func madJoinCounts(_ message: EngineRawMessage) -> (Int, Int)? {
    guard let action = message.media.first(where: { $0 is TelegramMediaAction }) as? TelegramMediaAction else {
        return nil
    }
    switch action.action {
    case let .addedMembers(peerIds):
        return (max(1, peerIds.count), 0)
    case let .removedMembers(peerIds):
        return (0, max(1, peerIds.count))
    case .joinedByLink, .joinedByRequest, .joinedChannel, .joinedViaCommunity:
        return (1, 0)
    default:
        return nil
    }
}

enum MadCollapsedJoinsState {
    static let didChangeNotification = Notification.Name("MadCollapsedJoinsState.didChange")
    private(set) static var expanded = Set<EngineMessage.Id>()
    static let urlPrefix = "madjoins:"

    static func url(for id: EngineMessage.Id) -> String {
        return "\(urlPrefix)\(id.peerId.toInt64()):\(id.namespace):\(id.id)"
    }

    static func expand(url: String) -> Bool {
        guard url.hasPrefix(urlPrefix) else {
            return false
        }
        let parts = url.dropFirst(urlPrefix.count).split(separator: ":")
        guard parts.count == 3, let peerId = Int64(parts[0]), let namespace = Int32(parts[1]), let id = Int32(parts[2]) else {
            return true
        }
        expanded.insert(EngineMessage.Id(peerId: EnginePeer.Id(peerId), namespace: namespace, id: id))
        NotificationCenter.default.post(name: didChangeNotification, object: nil)
        return true
    }

    static func signal() -> Signal<Int, NoError> {
        return Signal { subscriber in
            subscriber.putNext(expanded.count)
            let observer = NotificationCenter.default.addObserver(forName: didChangeNotification, object: nil, queue: .main, using: { _ in
                subscriber.putNext(expanded.count)
            })
            return ActionDisposable {
                NotificationCenter.default.removeObserver(observer)
            }
        }
    }
}

struct MadCollapsedJoins {
    var skipped = Set<EngineMessage.Id>()
    var summaries: [EngineMessage.Id: (Int, Int)] = [:]
}

func madCollapsedJoins(_ messages: [EngineRawMessage], settings: InterfaceTuningSettings) -> MadCollapsedJoins {
    var result = MadCollapsedJoins()
    guard settings.collapseJoinMessages else {
        return result
    }
    var run: [(EngineMessage.Id, (Int, Int))] = []
    let flush = {
        if run.count >= 2, let last = run.last, !MadCollapsedJoinsState.expanded.contains(last.0) {
            var joined = 0
            var left = 0
            for item in run {
                joined += item.1.0
                left += item.1.1
                if item.0 != last.0 {
                    result.skipped.insert(item.0)
                }
            }
            result.summaries[last.0] = (joined, left)
        }
        run.removeAll()
    }
    for message in messages {
        if let counts = madJoinCounts(message) {
            run.append((message.id, counts))
        } else {
            flush()
        }
    }
    flush()
    return result
}

func madCollapsedJoinMessage(_ message: EngineRawMessage, counts: (Int, Int), strings: PresentationStrings) -> EngineRawMessage {
    let pack = strings.localFeatures.more.pack
    var parts: [String] = []
    if counts.0 > 0 {
        parts.append(pack.serviceJoined(counts.0))
    }
    if counts.1 > 0 {
        parts.append(pack.serviceLeft(counts.1))
    }
    let text = parts.joined(separator: ", ")
    return message.withUpdatedMedia([TelegramMediaAction(action: .customText(text: text, entities: [MessageTextEntity(range: 0 ..< (text as NSString).length, type: .TextUrl(url: MadCollapsedJoinsState.url(for: message.id)))], additionalAttributes: nil))])
}
