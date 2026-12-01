import Foundation
internal import TelegramApi
import Postbox
import SwiftSignalKit
import MtProtoKit

enum MultiplexedRequestTarget: Equatable, Hashable, CustomStringConvertible {
    case main(Int)
    case cdn(Int)
    
    var description: String {
        switch self {
        case let .main(id):
            return "dc\(id)"
        case let .cdn(id):
            return "cdn\(id)"
        }
    }
}

private struct MultiplexedRequestTargetKey: Equatable, Hashable {
    let target: MultiplexedRequestTarget
    let continueInBackground: Bool
}

private final class RequestData {
    let id: Int32
    let consumerId: Int64
    let resourceId: String?
    let target: MultiplexedRequestTarget
    let functionDescription: FunctionDescription
    let payload: Buffer
    let tag: MediaResourceFetchTag?
    let continueInBackground: Bool
    let automaticFloodWait: Bool
    let onFloodWaitError: ((String) -> Void)?
    let expectedResponseSize: Int32?
    let deserializeResponse: (Buffer) -> Any?
    let completed: (Any, NetworkResponseInfo) -> Void
    let error: (MTRpcError, Double) -> Void
    
    init(id: Int32, consumerId: Int64, resourceId: String?, target: MultiplexedRequestTarget, functionDescription: FunctionDescription, payload: Buffer, tag: MediaResourceFetchTag?, continueInBackground: Bool, automaticFloodWait: Bool, onFloodWaitError: ((String) -> Void)?, expectedResponseSize: Int32?, deserializeResponse: @escaping (Buffer) -> Any?, completed: @escaping (Any, NetworkResponseInfo) -> Void, error: @escaping (MTRpcError, Double) -> Void) {
        self.id = id
        self.consumerId = consumerId
        self.resourceId = resourceId
        self.target = target
        self.functionDescription = functionDescription
        self.tag = tag
        self.continueInBackground = continueInBackground
        self.automaticFloodWait = automaticFloodWait
        self.onFloodWaitError = onFloodWaitError
        self.expectedResponseSize = expectedResponseSize
        self.payload = payload
        self.deserializeResponse = deserializeResponse
        self.completed = completed
        self.error = error
    }
}

private final class ExecutingRequestData {
    let requestId: Int32
    let floodKey: String
    let disposable: Disposable
    
    init(requestId: Int32, floodKey: String, disposable: Disposable) {
        self.requestId = requestId
        self.floodKey = floodKey
        self.disposable = disposable
    }
}

private final class RequestTargetContext {
    let id: Int32
    let worker: Download
    var requests: [ExecutingRequestData]
    
    init(id: Int32, worker: Download) {
        self.id = id
        self.worker = worker
        self.requests = []
    }
}

private struct MultiplexedRequestTargetTimerKey: Equatable, Hashable {
    let key: MultiplexedRequestTargetKey
    let id: Int32
}

private typealias SignalKitTimer = SwiftSignalKit.Timer

private func multiplexedFloodWaitSeconds(_ error: MTRpcError) -> Int? {
    let description: String = error.errorDescription
    for prefix in ["FLOOD_WAIT_", "FLOOD_PREMIUM_WAIT_"] {
        if let range = description.range(of: prefix), let seconds = Int(description[range.upperBound...].prefix(while: { $0.isNumber })) {
            return max(1, seconds)
        }
    }
    return nil
}

struct NetworkResponseInfo {
    var timestamp: Double
    var networkType: NetworkStatsContext.NetworkType
    var networkDuration: Double
}

private final class MultiplexedRequestManagerContext {
    final class RequestManagerPriorityContext {
        var resourceCounters: [String: Bag<Int>] = [:]
    }
    
    private let queue: Queue
    private let takeWorker: (MultiplexedRequestTarget, MediaResourceFetchTag?, Bool) -> Download?
    private let cdnMaxRequestsPerWorker: Int
    private let cdnMaxWorkersPerTarget: Int
    
    private let priorityContext = RequestManagerPriorityContext()
    private var queuedRequests: [RequestData] = []
    private var nextId: Int32 = 0
    
    private var targetContexts: [MultiplexedRequestTargetKey: [RequestTargetContext]] = [:]
    private var emptyTargetDisposables: [MultiplexedRequestTargetTimerKey: Disposable] = [:]
    
    private var floodBlockedUntil: [String: Double] = [:]
    private var floodProbingKeys = Set<String>()
    private var floodTimers: [String: Disposable] = [:]
    
    init(queue: Queue, cdnMaxRequestsPerWorker: Int, cdnMaxWorkersPerTarget: Int, takeWorker: @escaping (MultiplexedRequestTarget, MediaResourceFetchTag?, Bool) -> Download?) {
        self.queue = queue
        self.cdnMaxRequestsPerWorker = cdnMaxRequestsPerWorker
        self.cdnMaxWorkersPerTarget = cdnMaxWorkersPerTarget
        self.takeWorker = takeWorker
    }
    
    deinit {
        for targetContextList in self.targetContexts.values {
            for targetContext in targetContextList {
                for request in targetContext.requests {
                    request.disposable.dispose()
                }
            }
        }
        for disposable in emptyTargetDisposables.values {
            disposable.dispose()
        }
        for disposable in floodTimers.values {
            disposable.dispose()
        }
    }
    
    func pushPriority(resourceId: String, priority: Int) -> Disposable {
        let queue = self.queue
        
        let counters: Bag<Int>
        if let current = self.priorityContext.resourceCounters[resourceId] {
            counters = current
        } else {
            counters = Bag()
            self.priorityContext.resourceCounters[resourceId] = counters
        }
        
        let index = counters.add(priority)
        
        self.updateState()
        
        return ActionDisposable { [weak self, weak counters] in
            queue.async {
                guard let `self` = self else {
                    return
                }
                
                if let current = self.priorityContext.resourceCounters[resourceId], current === counters {
                    current.remove(index)
                    if current.isEmpty {
                        self.priorityContext.resourceCounters.removeValue(forKey: resourceId)
                    }
                    self.updateState()
                }
            }
        }
    }
    
    func request(to target: MultiplexedRequestTarget, consumerId: Int64, resourceId: String?, data: (FunctionDescription, Buffer, (Buffer) -> Any?), tag: MediaResourceFetchTag?, continueInBackground: Bool, automaticFloodWait: Bool, onFloodWaitError: ((String) -> Void)? = nil, expectedResponseSize: Int32?, completed: @escaping (Any, NetworkResponseInfo) -> Void, error: @escaping (MTRpcError, Double) -> Void) -> Disposable {
        let targetKey = MultiplexedRequestTargetKey(target: target, continueInBackground: continueInBackground)
        
        let requestId = self.nextId
        self.nextId += 1
        self.queuedRequests.append(RequestData(id: requestId, consumerId: consumerId, resourceId: resourceId, target: target, functionDescription: data.0, payload: data.1, tag: tag, continueInBackground: continueInBackground, automaticFloodWait: automaticFloodWait, onFloodWaitError: onFloodWaitError, expectedResponseSize: expectedResponseSize, deserializeResponse: { buffer in
            return data.2(buffer)
        }, completed: { result, info in
            completed(result, info)
        }, error: { e, timestamp in
            error(e, timestamp)
        }))
        
        self.updateState()
        
        let queue = self.queue
        return ActionDisposable { [weak self] in
            queue.async {
                guard let strongSelf = self else {
                    return
                }
                for i in 0 ..< strongSelf.queuedRequests.count {
                    if strongSelf.queuedRequests[i].id == requestId {
                        strongSelf.queuedRequests.remove(at: i)
                        break
                    }
                }
                
                if strongSelf.targetContexts[targetKey] != nil {
                    outer: for targetContext in strongSelf.targetContexts[targetKey]! {
                        for i in 0 ..< targetContext.requests.count {
                            if targetContext.requests[i].requestId == requestId {
                                targetContext.requests[i].disposable.dispose()
                                targetContext.requests.remove(at: i)
                                break outer
                            }
                        }
                    }
                }
                
                strongSelf.updateState()
            }
        }
    }
    
    private func limits(_ target: MultiplexedRequestTarget) -> (requestsPerWorker: Int, workersPerTarget: Int) {
        switch target {
        case .main:
            return (3, 4)
        case .cdn:
            return (self.cdnMaxRequestsPerWorker, self.cdnMaxWorkersPerTarget)
        }
    }
    
    private func completeExecutingRequest(_ request: RequestData, requestId: Int32, context: RequestTargetContext?, result: Any, info: NetworkResponseInfo) {
        if let context {
            for i in 0 ..< context.requests.count {
                if context.requests[i].requestId == requestId {
                    context.requests.remove(at: i)
                    break
                }
            }
        }
        self.floodProbingKeys.remove(self.floodKey(request))
        request.completed(result, info)
        self.updateState()
    }
    
    private func floodKey(_ request: RequestData) -> String {
        if let resourceId = request.resourceId {
            return "\(request.target)/\(resourceId)"
        }
        return "\(request.target)/\(request.functionDescription.name)"
    }
    
    private func isFloodBlocked(_ key: String) -> Bool {
        guard let until = self.floodBlockedUntil[key] else {
            return false
        }
        if until > CFAbsoluteTimeGetCurrent() {
            return true
        }
        self.floodBlockedUntil.removeValue(forKey: key)
        return false
    }
    
    private func hasExecutingRequest(floodKey: String, target: MultiplexedRequestTarget) -> Bool {
        for (targetKey, contexts) in self.targetContexts where targetKey.target == target {
            for context in contexts {
                if context.requests.contains(where: { $0.floodKey == floodKey }) {
                    return true
                }
            }
        }
        return false
    }
    
    private func canDispatch(_ request: RequestData) -> Bool {
        if self.floodBlockedUntil.isEmpty && self.floodProbingKeys.isEmpty {
            return true
        }
        let key = self.floodKey(request)
        if self.isFloodBlocked(key) {
            return false
        }
        if self.floodProbingKeys.contains(key) && self.hasExecutingRequest(floodKey: key, target: request.target) {
            return false
        }
        return true
    }
    
    private func applyFloodWait(key: String, seconds: Int) {
        let now = CFAbsoluteTimeGetCurrent()
        let until = max(self.floodBlockedUntil[key] ?? 0.0, now + Double(seconds))
        self.floodBlockedUntil[key] = until
        self.floodProbingKeys.insert(key)
        Logger.shared.log("MultiplexedRequestManager", "\(key): flood wait \(seconds)s, pausing its requests")
        
        self.floodTimers[key]?.dispose()
        let disposable = MetaDisposable()
        self.floodTimers[key] = disposable
        disposable.set((Signal<Never, NoError>.complete()
        |> delay(max(0.0, until - now), queue: self.queue)
        |> deliverOn(self.queue)).start(completed: { [weak self] in
            guard let self else {
                return
            }
            self.floodTimers.removeValue(forKey: key)
            self.updateState()
        }))
    }

    private func isTargetSaturated(_ targetKey: MultiplexedRequestTargetKey) -> Bool {
        let (maxRequestsPerWorker, maxWorkersPerTarget) = self.limits(targetKey.target)
        guard let contexts = self.targetContexts[targetKey], contexts.count >= maxWorkersPerTarget else {
            return false
        }
        for context in contexts {
            if context.requests.count < maxRequestsPerWorker {
                return false
            }
        }
        return true
    }
    
    private func updateState() {
        var checkedTargets = Set<MultiplexedRequestTargetKey>()
        var hasAvailableTarget = false
        for request in self.queuedRequests {
            let targetKey = MultiplexedRequestTargetKey(target: request.target, continueInBackground: request.continueInBackground)
            if checkedTargets.insert(targetKey).inserted, !self.isTargetSaturated(targetKey), self.canDispatch(request) {
                hasAvailableTarget = true
                break
            }
        }
        if !hasAvailableTarget {
            self.checkEmptyContexts()
            return
        }
        
        var resourcePriorities: [String: Int] = [:]
        let prioritizedRequests = self.queuedRequests.map { request -> (priority: Int, request: RequestData) in
            guard let resourceId = request.resourceId else {
                return (0, request)
            }
            if let priority = resourcePriorities[resourceId] {
                return (priority, request)
            }
            let priority = self.priorityContext.resourceCounters[resourceId].flatMap { $0.copyItems().max() } ?? 0
            resourcePriorities[resourceId] = priority
            return (priority, request)
        }
        var saturatedTargets = Set<MultiplexedRequestTargetKey>()
        
        for (_, request) in prioritizedRequests.sorted(by: { lhs, rhs in
            if lhs.priority != rhs.priority {
                return lhs.priority > rhs.priority
            }
            
            return lhs.request.id < rhs.request.id
        }) {
            let targetKey = MultiplexedRequestTargetKey(target: request.target, continueInBackground: request.continueInBackground)
            if saturatedTargets.contains(targetKey) {
                continue
            }
            if !self.canDispatch(request) {
                continue
            }
            let (maxRequestsPerWorker, maxWorkersPerTarget) = self.limits(request.target)
            
            if self.targetContexts[targetKey] == nil {
                self.targetContexts[targetKey] = []
            }
            var selectedContext: RequestTargetContext?
            for targetContext in self.targetContexts[targetKey]! {
                if targetContext.requests.count < maxRequestsPerWorker {
                    selectedContext = targetContext
                    break
                }
            }
            if selectedContext == nil {
                if self.targetContexts[targetKey]!.count < maxWorkersPerTarget {
                    if let worker = self.takeWorker(request.target, request.tag, request.continueInBackground) {
                        let contextId = self.nextId
                        self.nextId += 1
                        let targetContext = RequestTargetContext(id: contextId, worker: worker)
                        self.targetContexts[targetKey]!.append(targetContext)
                        selectedContext = targetContext
                    } else {
                        Logger.shared.log("MultiplexedRequestManager", "couldn't take worker")
                    }
                } else {
                    saturatedTargets.insert(targetKey)
                }
            }
            if let selectedContext = selectedContext {
                let disposable = MetaDisposable()
                let requestId = request.id
                selectedContext.requests.append(ExecutingRequestData(requestId: requestId, floodKey: self.floodKey(request), disposable: disposable))
                let queue = self.queue
                #if DEBUG
                // Only with a profile: without one, the request does no more than in a release build.
                let shaping: (shaper: DebugNetworkShaper, sentAt: Double, responseBytes: Atomic<Int>)? = DebugNetworkShaper.shared.map { shaper in
                    return (shaper, CFAbsoluteTimeGetCurrent(), Atomic<Int>(value: 0))
                }
                let deserializeResponse: (Buffer) -> Any?
                if let shaping {
                    let deserialize = request.deserializeResponse
                    deserializeResponse = { buffer in
                        let _ = shaping.responseBytes.swap(Int(buffer.size))
                        return deserialize(buffer)
                    }
                } else {
                    deserializeResponse = request.deserializeResponse
                }
                #else
                let deserializeResponse = request.deserializeResponse
                #endif
                let handlesFloodWait: Bool
                if request.automaticFloodWait, case .main = request.target {
                    handlesFloodWait = true
                } else {
                    handlesFloodWait = false
                }
                disposable.set(selectedContext.worker.rawRequest((request.functionDescription, request.payload, deserializeResponse), automaticFloodWait: handlesFloodWait ? false : request.automaticFloodWait, onFloodWaitError: request.onFloodWaitError, expectedResponseSize: request.expectedResponseSize).start(next: { [weak self, weak selectedContext] result, info in
                    queue.async {
                        guard let strongSelf = self else {
                            return
                        }
                        #if DEBUG
                        if let shaping {
                            let now = CFAbsoluteTimeGetCurrent()
                            let hold = shaping.shaper.holdDuration(bytes: shaping.responseBytes.with { $0 }, sentAt: shaping.sentAt, now: now)
                            // The request's network time is the shaped link's, as the download meter
                            // (`DownloadThroughputMeter`) must see it.
                            var shapedInfo = info
                            shapedInfo.networkDuration = max(info.networkDuration, now + max(0.0, hold) - shaping.sentAt)
                            if hold > 0.0 {
                                // The request keeps its worker slot while held; one disposed meanwhile delivers nothing.
                                queue.after(hold, { [weak strongSelf, weak selectedContext] in
                                    guard let strongSelf, let selectedContext, selectedContext.requests.contains(where: { $0.requestId == requestId }) else {
                                        return
                                    }
                                    strongSelf.completeExecutingRequest(request, requestId: requestId, context: selectedContext, result: result, info: shapedInfo)
                                })
                                return
                            }
                            strongSelf.completeExecutingRequest(request, requestId: requestId, context: selectedContext, result: result, info: shapedInfo)
                            return
                        }
                        #endif
                        strongSelf.completeExecutingRequest(request, requestId: requestId, context: selectedContext, result: result, info: info)
                    }
                }, error: { [weak self, weak selectedContext] error, timestamp in
                    queue.async {
                        guard let strongSelf = self else {
                            return
                        }
                        if handlesFloodWait, let seconds = multiplexedFloodWaitSeconds(error) {
                            if let selectedContext, let index = selectedContext.requests.firstIndex(where: { $0.requestId == requestId }) {
                                selectedContext.requests.remove(at: index)
                                strongSelf.queuedRequests.append(request)
                            }
                            strongSelf.applyFloodWait(key: strongSelf.floodKey(request), seconds: seconds)
                            strongSelf.updateState()
                            return
                        }
                        request.error(error, timestamp)
                        if let selectedContext = selectedContext {
                            for i in 0 ..< selectedContext.requests.count {
                                if selectedContext.requests[i].requestId == requestId {
                                    selectedContext.requests.remove(at: i)
                                    break
                                }
                            }
                        }
                        strongSelf.updateState()
                    }
                }))
                
                if let requestIndex = self.queuedRequests.firstIndex(where: { $0 === request }) {
                    self.queuedRequests.remove(at: requestIndex)
                }
                continue
            }
        }
        
        self.checkEmptyContexts()
    }
    
    private func checkEmptyContexts() {
        for (targetKey, contexts) in self.targetContexts {
            for context in contexts {
                let key = MultiplexedRequestTargetTimerKey(key: targetKey, id: context.id)
                if context.requests.isEmpty {
                    if self.emptyTargetDisposables[key] == nil {
                        let disposable = MetaDisposable()
                        self.emptyTargetDisposables[key] = disposable
                        
                        disposable.set((Signal<Never, NoError>.complete()
                        |> delay(20 * 60, queue: self.queue)
                        |> deliverOn(self.queue)).start(completed: { [weak self] in
                            guard let strongSelf = self else {
                                return
                            }
                            strongSelf.emptyTargetDisposables.removeValue(forKey: key)
                            if strongSelf.targetContexts[targetKey] != nil {
                                for i in 0 ..< strongSelf.targetContexts[targetKey]!.count {
                                    if strongSelf.targetContexts[targetKey]![i].id == key.id {
                                        strongSelf.targetContexts[targetKey]!.remove(at: i)
                                        break
                                    }
                                }
                            }
                        }))
                    }
                } else {
                    if let disposable = self.emptyTargetDisposables[key] {
                        disposable.dispose()
                        self.emptyTargetDisposables.removeValue(forKey: key)
                    }
                }
            }
        }
    }
}

final class MultiplexedRequestManager {
    private let queue = Queue()
    private let context: QueueLocalObject<MultiplexedRequestManagerContext>
    
    init(cdnMaxRequestsPerWorker: Int = 3, cdnMaxWorkersPerTarget: Int = 4, takeWorker: @escaping (MultiplexedRequestTarget, MediaResourceFetchTag?, Bool) -> Download?) {
        let queue = self.queue
        self.context = QueueLocalObject(queue: self.queue, generate: {
            return MultiplexedRequestManagerContext(queue: queue, cdnMaxRequestsPerWorker: cdnMaxRequestsPerWorker, cdnMaxWorkersPerTarget: cdnMaxWorkersPerTarget, takeWorker: takeWorker)
        })
    }
    
    func pushPriority(resourceId: String, priority: Int) -> Disposable {
        let disposable = MetaDisposable()
        self.context.with { context in
            disposable.set(context.pushPriority(resourceId: resourceId, priority: priority))
        }
        return disposable
    }
    
    func request<T>(to target: MultiplexedRequestTarget, consumerId: Int64, resourceId: String?, data: (FunctionDescription, Buffer, DeserializeFunctionResponse<T>), tag: MediaResourceFetchTag?, continueInBackground: Bool, automaticFloodWait: Bool = true, onFloodWaitError: ((String) -> Void)? = nil, expectedResponseSize: Int32?) -> Signal<T, MTRpcError> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.context.with { context in
                disposable.set(context.request(to: target, consumerId: consumerId, resourceId: resourceId, data: (data.0, data.1, { buffer in
                    return data.2.parse(buffer)
                }), tag: tag, continueInBackground: continueInBackground, automaticFloodWait: automaticFloodWait, onFloodWaitError: onFloodWaitError, expectedResponseSize: expectedResponseSize, completed: { result, _ in
                    if let result = result as? T {
                        subscriber.putNext(result)
                        subscriber.putCompletion()
                    } else {
                        subscriber.putError(MTRpcError(errorCode: 500, errorDescription: "TL_VERIFICATION_ERROR"))
                    }
                }, error: { error, _ in
                    subscriber.putError(error)
                }))
            }
            return disposable
        }
    }
    
    func requestWithAdditionalInfo<T>(to target: MultiplexedRequestTarget, consumerId: Int64, resourceId: String?, data: (FunctionDescription, Buffer, DeserializeFunctionResponse<T>), tag: MediaResourceFetchTag?, continueInBackground: Bool, automaticFloodWait: Bool = true, onFloodWaitError: ((String) -> Void)? = nil, expectedResponseSize: Int32?) -> Signal<(T, NetworkResponseInfo), (MTRpcError, Double)> {
        return Signal { subscriber in
            let disposable = MetaDisposable()
            self.context.with { context in
                disposable.set(context.request(to: target, consumerId: consumerId, resourceId: resourceId, data: (data.0, data.1, { buffer in
                    return data.2.parse(buffer)
                }), tag: tag, continueInBackground: continueInBackground, automaticFloodWait: automaticFloodWait, onFloodWaitError: onFloodWaitError, expectedResponseSize: expectedResponseSize, completed: { result, info in
                    if let result = result as? T {
                        subscriber.putNext((result, info))
                        subscriber.putCompletion()
                    } else {
                        subscriber.putError((MTRpcError(errorCode: 500, errorDescription: "TL_VERIFICATION_ERROR"), info.timestamp))
                    }
                }, error: { error, timestamp in
                    subscriber.putError((error, timestamp))
                }))
            }
            return disposable
        }
    }
}
