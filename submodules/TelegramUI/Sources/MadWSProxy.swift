import Foundation
import UIKit
import Network
import SwiftSignalKit
import TelegramCore
import Display
import AccountContext
import TelegramPresentationData
import TelegramUIPreferences
import PresentationDataUtils
import UndoUI

private enum MadWSProxyAttempt {
    case webSocket(id: String, target: MadRawWebSocket.Target, timeout: Double, cloudflareDomain: String?)
    case direct(id: String)

    var id: String {
        switch self {
        case let .webSocket(id, _, _, _), let .direct(id):
            return id
        }
    }
}

private enum MadWSProxyRoutes {
    static let webAddress = "149.154.167.220"
    static let frontingServerName = "sprinthost.ru"
    static let redirectedDcs: Set<Int> = [2, 4]
    private static let lock = NSLock()
    private static var failedUntil: [String: Double] = [:]
    private static var lastSuccess: [Int: String] = [:]

    static func attempts(dc: Int, isMedia: Bool, cloudflare: Bool, workers: [String], cloudflareDomains: [String]) -> [MadWSProxyAttempt] {
        var result: [MadWSProxyAttempt] = []
        let hosts = MadWSProxyProtocol.webSocketHosts(dc: dc, isMedia: isMedia)
        let redirected = redirectedDcs.contains(dc == 203 ? 2 : dc)
        for host in hosts {
            result.append(.webSocket(id: "ws:\(host)", target: MadRawWebSocket.Target(connectHost: redirected ? webAddress : host, hostHeader: host, tls: true, serverName: host, verifyHost: host, path: "/apiws"), timeout: 5.0, cloudflareDomain: nil))
        }
        if redirected {
            for host in hosts {
                result.append(.webSocket(id: "front:\(host)", target: MadRawWebSocket.Target(connectHost: webAddress, hostHeader: host, tls: true, serverName: frontingServerName, verifyHost: "web.telegram.org", path: "/apiws"), timeout: 5.0, cloudflareDomain: nil))
            }
        }
        if let destination = MadWSProxyProtocol.directAddresses[dc] {
            let path = "/apiws?dst=\(destination)&dc=\(dc)"
            for worker in workers.shuffled() {
                result.append(.webSocket(id: "worker:\(worker):\(dc)", target: MadRawWebSocket.Target(connectHost: worker, hostHeader: worker, tls: true, serverName: worker, verifyHost: worker, path: path), timeout: 8.0, cloudflareDomain: nil))
            }
            for worker in workers.prefix(1) {
                result.append(.webSocket(id: "workerplain:\(worker):\(dc)", target: MadRawWebSocket.Target(connectHost: worker, hostHeader: worker, tls: false, serverName: nil, verifyHost: nil, path: path), timeout: 8.0, cloudflareDomain: nil))
            }
        }
        let bases: [String]
        if !cloudflareDomains.isEmpty {
            bases = cloudflareDomains.shuffled()
        } else if cloudflare {
            bases = MadCloudflareDomains.ordered(dc: dc)
        } else {
            bases = []
        }
        if !bases.isEmpty {
            let effective = dc
            for base in bases.prefix(4) {
                let host = "kws\(effective).\(base)"
                result.append(.webSocket(id: "cf:\(host)", target: MadRawWebSocket.Target(connectHost: host, hostHeader: host, tls: true, serverName: host, verifyHost: host, path: "/apiws"), timeout: 5.0, cloudflareDomain: base))
            }
            for base in bases.prefix(2) {
                let host = "kws\(effective).\(base)"
                result.append(.webSocket(id: "cfplain:\(host)", target: MadRawWebSocket.Target(connectHost: host, hostHeader: host, tls: false, serverName: nil, verifyHost: nil, path: "/apiws"), timeout: 5.0, cloudflareDomain: base))
            }
        }
        result.append(.direct(id: "direct:\(dc)"))
        let now = Date().timeIntervalSince1970
        lock.lock()
        let preferredId = lastSuccess[dc]
        let failed = failedUntil
        lock.unlock()
        var ordered = result.filter { failed[$0.id].map { $0 <= now } ?? true }
        if ordered.isEmpty {
            ordered = result
        }
        if let preferredId, let index = ordered.firstIndex(where: { $0.id == preferredId }) {
            let item = ordered.remove(at: index)
            ordered.insert(item, at: 0)
        }
        return ordered
    }

    static func markFailed(_ id: String) {
        lock.lock()
        failedUntil[id] = Date().timeIntervalSince1970 + 60.0
        lock.unlock()
    }

    static func markSucceeded(_ id: String, dc: Int) {
        lock.lock()
        failedUntil.removeValue(forKey: id)
        lastSuccess[dc] = id
        lock.unlock()
    }
}

private final class MadWSProxySession {
    private let queue: DispatchQueue
    private let local: NWConnection
    private let secret: Data
    private let cloudflare: Bool
    private let workers: [String]
    private let cloudflareDomains: [String]
    private var handshakeBuffer = Data()
    private var context: MadWSProxyProtocol.CryptoContext?
    private var splitter: MadWSProxyProtocol.PacketSplitter?
    private var relayInit = Data()
    private var attempts: [MadWSProxyAttempt] = []
    private var dc = 0
    private var webSocket: MadRawWebSocket?
    private var tcp: NWConnection?
    private var upstreamReady = false
    private var pending: [(cipher: Data, plain: Data)] = []
    private var closed = false
    var onClose: (() -> Void)?

    init(connection: NWConnection, secret: Data, cloudflare: Bool, workers: [String], cloudflareDomains: [String], queue: DispatchQueue) {
        self.local = connection
        self.secret = secret
        self.cloudflare = cloudflare
        self.workers = workers
        self.cloudflareDomains = cloudflareDomains
        self.queue = queue
    }

    func start() {
        self.local.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled:
                self?.close()
            default:
                break
            }
        }
        self.local.start(queue: self.queue)
        self.readHandshake()
    }

    private func readHandshake() {
        let missing = MadWSProxyProtocol.handshakeLength - self.handshakeBuffer.count
        self.local.receive(minimumIncompleteLength: 1, maximumLength: missing) { [weak self] data, _, isComplete, error in
            guard let self, !self.closed else {
                return
            }
            if let data {
                self.handshakeBuffer.append(data)
            }
            if error != nil || (isComplete && self.handshakeBuffer.count < MadWSProxyProtocol.handshakeLength) {
                self.close()
                return
            }
            if self.handshakeBuffer.count < MadWSProxyProtocol.handshakeLength {
                self.readHandshake()
                return
            }
            self.handshakeReceived()
        }
    }

    private func handshakeReceived() {
        guard let handshake = MadWSProxyProtocol.parseHandshake(self.handshakeBuffer, secret: self.secret) else {
            self.close()
            return
        }
        var dc = handshake.dc
        if dc >= 10000 {
            dc -= 10000
        }
        self.dc = dc
        let relayInit = MadWSProxyProtocol.makeRelayInit(protoTag: handshake.protoTag, dcIndex: handshake.isMedia ? -dc : dc)
        guard let context = MadWSProxyProtocol.CryptoContext(clientPrekeyAndIv: handshake.prekeyAndIv, secret: self.secret, relayInit: relayInit) else {
            self.close()
            return
        }
        self.relayInit = relayInit
        self.context = context
        self.splitter = MadWSProxyProtocol.PacketSplitter(protoTag: handshake.protoTag)
        self.attempts = MadWSProxyRoutes.attempts(dc: dc, isMedia: handshake.isMedia, cloudflare: self.cloudflare, workers: self.workers, cloudflareDomains: self.cloudflareDomains)
        self.tryNextAttempt()
        self.readClient()
    }

    private func tryNextAttempt() {
        guard !self.closed else {
            return
        }
        guard !self.attempts.isEmpty else {
            self.close()
            return
        }
        let attempt = self.attempts.removeFirst()
        switch attempt {
        case let .webSocket(id, target, timeout, cloudflareDomain):
            let socket = MadRawWebSocket(queue: self.queue, target: target)
            self.webSocket = socket
            socket.open(timeout: timeout) { [weak self, weak socket] success in
                guard let self, let socket, !self.closed, self.webSocket === socket else {
                    return
                }
                if !success {
                    MadWSProxyRoutes.markFailed(id)
                    self.webSocket = nil
                    self.tryNextAttempt()
                    return
                }
                MadWSProxyRoutes.markSucceeded(id, dc: self.dc)
                if let cloudflareDomain {
                    MadCloudflareDomains.remember(dc: self.dc, domain: cloudflareDomain)
                }
                socket.onMessage = { [weak self] data in
                    self?.deliver(data)
                }
                socket.onClose = { [weak self] in
                    self?.close()
                }
                socket.send(self.relayInit)
                self.upstreamReady = true
                self.flushPending()
            }
        case let .direct(id):
            guard let address = MadWSProxyProtocol.directAddresses[self.dc], let port = NWEndpoint.Port(rawValue: 443) else {
                self.tryNextAttempt()
                return
            }
            let connection = NWConnection(host: NWEndpoint.Host(address), port: port, using: .tcp)
            self.tcp = connection
            connection.stateUpdateHandler = { [weak self, weak connection] state in
                guard let self, let connection, !self.closed, self.tcp === connection else {
                    return
                }
                switch state {
                case .ready:
                    MadWSProxyRoutes.markSucceeded(id, dc: self.dc)
                    connection.send(content: self.relayInit, completion: .contentProcessed({ _ in }))
                    self.upstreamReady = true
                    self.flushPending()
                    self.receiveDirect(connection)
                case .failed, .cancelled:
                    if self.upstreamReady {
                        self.close()
                    } else {
                        MadWSProxyRoutes.markFailed(id)
                        self.tcp = nil
                        self.tryNextAttempt()
                    }
                default:
                    break
                }
            }
            connection.start(queue: self.queue)
        }
    }

    private func readClient() {
        self.local.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self, !self.closed else {
                return
            }
            if let data, !data.isEmpty, let context = self.context {
                let plain = context.clientDecrypt.update(data)
                let cipher = context.relayEncrypt.update(plain)
                if self.upstreamReady {
                    self.sendUpstream(cipher: cipher, plain: plain)
                } else {
                    self.pending.append((cipher, plain))
                }
            }
            if error != nil || isComplete {
                self.close()
                return
            }
            self.readClient()
        }
    }

    private func flushPending() {
        let items = self.pending
        self.pending = []
        for item in items {
            self.sendUpstream(cipher: item.cipher, plain: item.plain)
        }
    }

    private func sendUpstream(cipher: Data, plain: Data) {
        if let webSocket = self.webSocket {
            let parts = self.splitter?.split(cipher: cipher, plain: plain) ?? [cipher]
            for part in parts {
                webSocket.send(part)
            }
        } else if let tcp = self.tcp {
            tcp.send(content: cipher, completion: .contentProcessed({ [weak self] error in
                if error != nil {
                    self?.close()
                }
            }))
        }
    }

    private func receiveDirect(_ connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self, !self.closed else {
                return
            }
            if let data, !data.isEmpty {
                self.deliver(data)
            }
            if error != nil || isComplete {
                self.close()
                return
            }
            self.receiveDirect(connection)
        }
    }

    private func deliver(_ data: Data) {
        guard let context = self.context, !self.closed else {
            return
        }
        let plain = context.relayDecrypt.update(data)
        let output = context.clientEncrypt.update(plain)
        self.local.send(content: output, completion: .contentProcessed({ [weak self] error in
            if error != nil {
                self?.close()
            }
        }))
    }

    func close() {
        if self.closed {
            return
        }
        self.closed = true
        let webSocket = self.webSocket
        self.webSocket = nil
        webSocket?.onClose = nil
        webSocket?.close()
        self.tcp?.cancel()
        self.tcp = nil
        self.local.cancel()
        let onClose = self.onClose
        self.onClose = nil
        onClose?()
    }
}

final class MadWSProxyBridge {
    static let shared = MadWSProxyBridge()

    private let queue = DispatchQueue(label: "mad.wsproxy")
    private let urlSession: URLSession
    var cloudflare = true
    var workers: [String] = []
    var cloudflareDomains: [String] = []
    private var listener: NWListener?
    private var sessions: [ObjectIdentifier: MadWSProxySession] = [:]
    private var port: UInt16 = 0
    private var secret = Data()
    private var wanted = false

    private init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = false
        configuration.timeoutIntervalForRequest = 15.0
        configuration.httpShouldUsePipelining = false
        self.urlSession = URLSession(configuration: configuration)
    }

    func start(port: UInt16, secret: Data, cloudflare: Bool, workers: [String], cloudflareDomains: [String]) {
        if cloudflare {
            MadCloudflareDomains.refreshIfNeeded(session: self.urlSession)
        }
        self.queue.async {
            self.cloudflare = cloudflare
            self.workers = workers
            self.cloudflareDomains = cloudflareDomains
            self.wanted = true
            if self.listener != nil && self.port == port && self.secret == secret {
                return
            }
            self.port = port
            self.secret = secret
            self.restartListener()
        }
    }

    func stop() {
        self.queue.async {
            self.wanted = false
            self.listener?.cancel()
            self.listener = nil
            let sessions = Array(self.sessions.values)
            self.sessions.removeAll()
            for session in sessions {
                session.close()
            }
        }
    }

    private func restartListener() {
        self.listener?.cancel()
        self.listener = nil
        guard self.wanted, let port = NWEndpoint.Port(rawValue: self.port) else {
            return
        }
        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: port)
        guard let listener = try? NWListener(using: parameters) else {
            return
        }
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else {
                connection.cancel()
                return
            }
            let session = MadWSProxySession(connection: connection, secret: self.secret, cloudflare: self.cloudflare, workers: self.workers, cloudflareDomains: self.cloudflareDomains, queue: self.queue)
            let key = ObjectIdentifier(session)
            self.sessions[key] = session
            session.onClose = { [weak self] in
                self?.sessions.removeValue(forKey: key)
            }
            session.start()
        }
        listener.stateUpdateHandler = { [weak self, weak listener] state in
            guard let self else {
                return
            }
            switch state {
            case .failed, .cancelled:
                guard listener === self.listener, self.wanted else {
                    return
                }
                self.listener = nil
                self.queue.asyncAfter(deadline: .now() + 1.0) {
                    if self.wanted && self.listener == nil {
                        self.restartListener()
                    }
                }
            default:
                break
            }
        }
        self.listener = listener
        listener.start(queue: self.queue)
    }
}

final class MadWSProxyManager {
    static let shared = MadWSProxyManager()

    private static let secretKey = "mad.wsproxy.secret"
    private static let dismissedKey = "mad.wsproxy.suggestDismissedAt"
    static let port: UInt16 = 18443
    static let defaultWorkers = ["mad-ws.dhj9815.workers.dev"]
    static let host = "127.0.0.1"

    private var settingsDisposable: Disposable?
    private var statusDisposable: Disposable?
    private var isAttached = false

    private var secret: Data {
        if let value = UserDefaults.standard.data(forKey: MadWSProxyManager.secretKey), value.count == 16 {
            return value
        }
        let value = Data(MadWSProxyProtocol.randomBytes(16))
        UserDefaults.standard.set(value, forKey: MadWSProxyManager.secretKey)
        return value
    }

    var server: ProxyServerSettings {
        return ProxyServerSettings(host: MadWSProxyManager.host, port: Int32(MadWSProxyManager.port), connection: .mtp(secret: Data([0xdd]) + self.secret))
    }

    private func isOurs(_ server: ProxyServerSettings) -> Bool {
        return server.host == MadWSProxyManager.host && server.port == Int32(MadWSProxyManager.port)
    }

    func attach(context: AccountContext) {
        if self.isAttached {
            return
        }
        self.isAttached = true
        let accountManager = context.sharedContext.accountManager
        self.settingsDisposable = (interfaceTuningSettingsSignal()
        |> map { settings -> [String] in
            return [settings.webSocketConnection ? "1" : "0", settings.webSocketCloudflare ? "1" : "0", settings.webSocketWorkerDomains, settings.webSocketCloudflareDomains]
        }
        |> distinctUntilChanged
        |> deliverOnMainQueue).start(next: { [weak self] values in
            self?.apply(enabled: values[0] == "1", cloudflare: values[1] == "1", workers: MadWSProxyManager.parseWorkers(values[2]), cloudflareDomains: MadWSProxyManager.parseWorkers(values[3]), accountManager: accountManager)
        })
        self.statusDisposable = (context.account.network.connectionStatus
        |> map { status -> Bool in
            if case .connecting = status {
                return true
            }
            return false
        }
        |> distinctUntilChanged
        |> mapToSignal { connecting -> Signal<Bool, NoError> in
            if connecting {
                return .single(true) |> delay(15.0, queue: .mainQueue())
            }
            return .single(false)
        }
        |> deliverOnMainQueue).start(next: { [weak self, weak context] stuck in
            guard let self, let context, stuck else {
                return
            }
            self.suggestIfNeeded(context: context)
        })
    }

    static func parseWorkers(_ value: String) -> [String] {
        var result: [String] = []
        for item in value.split(whereSeparator: { $0 == "," || $0 == ";" || $0 == " " || $0.isNewline }) {
            var domain = item.trimmingCharacters(in: .whitespaces).lowercased()
            if domain.hasPrefix("https://") {
                domain = String(domain.dropFirst(8))
            } else if domain.hasPrefix("http://") {
                domain = String(domain.dropFirst(7))
            }
            while domain.hasSuffix("/") {
                domain = String(domain.dropLast())
            }
            if MadCloudflareDomains.isValid(domain), !result.contains(domain) {
                result.append(domain)
            }
        }
        return result
    }

    private func apply(enabled: Bool, cloudflare: Bool, workers: [String], cloudflareDomains: [String], accountManager: AccountManager<TelegramAccountManagerTypes>) {
        let server = self.server
        if enabled {
            let effectiveWorkers = workers + (cloudflare ? MadWSProxyManager.defaultWorkers.filter { !workers.contains($0) } : [])
            MadWSProxyBridge.shared.start(port: MadWSProxyManager.port, secret: self.secret, cloudflare: cloudflare, workers: effectiveWorkers, cloudflareDomains: cloudflareDomains)
        } else {
            MadWSProxyBridge.shared.stop()
        }
        let _ = updateProxySettingsInteractively(accountManager: accountManager, { [weak self] settings in
            guard let self else {
                return settings
            }
            var settings = settings
            let wasActive = settings.activeServer.flatMap { self.isOurs($0) } ?? false
            settings.servers.removeAll(where: { self.isOurs($0) })
            if enabled {
                settings.servers.insert(server, at: 0)
                settings.activeServer = server
                settings.enabled = true
            } else if wasActive {
                settings.activeServer = nil
                settings.enabled = false
            }
            return settings
        }).start()
    }

    private func suggestIfNeeded(context: AccountContext) {
        guard UIApplication.shared.applicationState == .active, !InterfaceTuningSettingsStore.shared.cached.webSocketConnection else {
            return
        }
        let dismissedAt = UserDefaults.standard.double(forKey: MadWSProxyManager.dismissedKey)
        if dismissedAt > 0 && Date().timeIntervalSince1970 - dismissedAt < 3 * 24 * 60 * 60 {
            return
        }
        let _ = (context.sharedContext.accountManager.sharedData(keys: [SharedDataKeys.proxySettings])
        |> take(1)
        |> deliverOnMainQueue).start(next: { [weak context] sharedData in
            guard let context else {
                return
            }
            let settings = sharedData.entries[SharedDataKeys.proxySettings]?.get(ProxySettings.self) ?? ProxySettings.defaultSettings
            if settings.enabled, settings.activeServer != nil {
                return
            }
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            let strings = presentationData.strings.localFeatures.more
            let alert = textAlertController(context: context, title: strings.webSocketSuggestTitle, text: strings.webSocketSuggestText, actions: [
                TextAlertAction(type: .genericAction, title: strings.webSocketSuggestLater, action: {
                    UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: MadWSProxyManager.dismissedKey)
                }),
                TextAlertAction(type: .defaultAction, title: strings.webSocketSuggestEnable, action: { [weak context] in
                    InterfaceTuningSettingsStore.shared.update { current in
                        var current = current
                        current.webSocketConnection = true
                        return current
                    }
                    if let context {
                        context.sharedContext.mainWindow?.present(UndoOverlayController(presentationData: presentationData, content: .info(title: nil, text: strings.webSocketEnabled, timeout: nil, customUndoText: nil), elevatedLayout: false, action: { _ in return false }), on: .root)
                    }
                })
            ])
            context.sharedContext.mainWindow?.present(alert, on: .root)
        })
    }
}
