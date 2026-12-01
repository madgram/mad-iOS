import Foundation
import Network
import Security

final class MadRawWebSocket {
    struct Target {
        let connectHost: String
        let hostHeader: String
        let tls: Bool
        let serverName: String?
        let verifyHost: String?
        let path: String
    }

    private let queue: DispatchQueue
    private let target: Target
    private var connection: NWConnection?
    private var buffer = Data()
    private var fragments = Data()
    private var isOpen = false
    private var closed = false
    private var timeoutWork: DispatchWorkItem?
    private var openCompletion: ((Bool) -> Void)?
    var onMessage: ((Data) -> Void)?
    var onClose: (() -> Void)?

    init(queue: DispatchQueue, target: Target) {
        self.queue = queue
        self.target = target
    }

    func open(timeout: Double, completion: @escaping (Bool) -> Void) {
        self.openCompletion = completion
        let parameters: NWParameters
        if self.target.tls {
            let tlsOptions = NWProtocolTLS.Options()
            let securityOptions = tlsOptions.securityProtocolOptions
            if let serverName = self.target.serverName {
                sec_protocol_options_set_tls_server_name(securityOptions, serverName)
            }
            sec_protocol_options_add_tls_application_protocol(securityOptions, "http/1.1")
            let verifyHost = self.target.verifyHost ?? self.target.serverName ?? self.target.hostHeader
            sec_protocol_options_set_verify_block(securityOptions, { _, trust, complete in
                let secTrust = sec_trust_copy_ref(trust).takeRetainedValue()
                SecTrustSetPolicies(secTrust, SecPolicyCreateSSL(true, verifyHost as CFString))
                complete(SecTrustEvaluateWithError(secTrust, nil))
            }, self.queue)
            parameters = NWParameters(tls: tlsOptions)
        } else {
            parameters = .tcp
        }
        let port = NWEndpoint.Port(rawValue: self.target.tls ? 443 : 80)!
        let connection = NWConnection(host: NWEndpoint.Host(self.target.connectHost), port: port, using: parameters)
        self.connection = connection
        let work = DispatchWorkItem { [weak self] in
            self?.finishOpen(false)
        }
        self.timeoutWork = work
        self.queue.asyncAfter(deadline: .now() + timeout, execute: work)
        connection.stateUpdateHandler = { [weak self] state in
            guard let self else {
                return
            }
            switch state {
            case .ready:
                self.sendUpgrade()
            case .failed, .cancelled:
                if self.isOpen {
                    self.close()
                } else {
                    self.finishOpen(false)
                }
            default:
                break
            }
        }
        connection.start(queue: self.queue)
    }

    private func finishOpen(_ success: Bool) {
        guard let completion = self.openCompletion else {
            return
        }
        self.openCompletion = nil
        self.timeoutWork?.cancel()
        self.timeoutWork = nil
        if success {
            self.isOpen = true
        } else {
            self.closed = true
            self.connection?.cancel()
            self.connection = nil
        }
        completion(success)
    }

    private func sendUpgrade() {
        let key = Data(MadWSProxyProtocol.randomBytes(16)).base64EncodedString()
        let request = "GET \(self.target.path) HTTP/1.1\r\nHost: \(self.target.hostHeader)\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: \(key)\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Protocol: binary\r\n\r\n"
        self.connection?.send(content: request.data(using: .utf8), completion: .contentProcessed({ [weak self] error in
            if error != nil {
                self?.finishOpen(false)
            }
        }))
        self.readUpgrade()
    }

    private func readUpgrade() {
        self.connection?.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, isComplete, error in
            guard let self, self.openCompletion != nil else {
                return
            }
            if let data {
                self.buffer.append(data)
            }
            if let range = self.buffer.range(of: Data("\r\n\r\n".utf8)) {
                let head = String(decoding: self.buffer[..<range.lowerBound], as: UTF8.self)
                self.buffer.removeSubrange(..<range.upperBound)
                let statusLine = head.split(separator: "\r\n").first.map(String.init) ?? ""
                let parts = statusLine.split(separator: " ")
                if parts.count >= 2, parts[1] == "101" {
                    self.finishOpen(true)
                    self.processFrames()
                    self.readFrames()
                } else {
                    self.finishOpen(false)
                }
                return
            }
            if error != nil || isComplete || self.buffer.count > 16384 {
                self.finishOpen(false)
                return
            }
            self.readUpgrade()
        }
    }

    private func readFrames() {
        self.connection?.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self, !self.closed else {
                return
            }
            if let data, !data.isEmpty {
                self.buffer.append(data)
                self.processFrames()
            }
            if error != nil || isComplete {
                self.close()
                return
            }
            if !self.closed {
                self.readFrames()
            }
        }
    }

    private func processFrames() {
        while !self.closed {
            let bytes = [UInt8](self.buffer.prefix(14))
            if bytes.count < 2 {
                return
            }
            let fin = (bytes[0] & 0x80) != 0
            let opcode = bytes[0] & 0x0f
            let masked = (bytes[1] & 0x80) != 0
            var length = Int(bytes[1] & 0x7f)
            var offset = 2
            if length == 126 {
                if bytes.count < 4 {
                    return
                }
                length = Int(bytes[2]) << 8 | Int(bytes[3])
                offset = 4
            } else if length == 127 {
                if bytes.count < 10 {
                    return
                }
                var value: UInt64 = 0
                for i in 2 ..< 10 {
                    value = value << 8 | UInt64(bytes[i])
                }
                if value > UInt64(64 * 1024 * 1024) {
                    self.close()
                    return
                }
                length = Int(value)
                offset = 10
            }
            var mask: [UInt8] = []
            if masked {
                if bytes.count < offset + 4 {
                    return
                }
                mask = Array(bytes[offset ..< offset + 4])
                offset += 4
            }
            if self.buffer.count < offset + length {
                return
            }
            let start = self.buffer.startIndex
            var payload = Data(self.buffer[(start + offset) ..< (start + offset + length)])
            self.buffer.removeSubrange(start ..< (start + offset + length))
            if masked {
                var unmasked = [UInt8](payload)
                for i in 0 ..< unmasked.count {
                    unmasked[i] ^= mask[i % 4]
                }
                payload = Data(unmasked)
            }
            switch opcode {
            case 0x0, 0x2:
                self.fragments.append(payload)
                if fin {
                    let message = self.fragments
                    self.fragments = Data()
                    self.onMessage?(message)
                }
            case 0x8:
                self.close()
                return
            case 0x9:
                self.sendFrame(opcode: 0xa, payload: payload)
            default:
                break
            }
        }
    }

    func send(_ data: Data) {
        self.sendFrame(opcode: 0x2, payload: data)
    }

    private func sendFrame(opcode: UInt8, payload: Data) {
        guard let connection = self.connection, !self.closed else {
            return
        }
        var frame = [UInt8]()
        frame.append(0x80 | opcode)
        let count = payload.count
        if count < 126 {
            frame.append(0x80 | UInt8(count))
        } else if count < 65536 {
            frame.append(0x80 | 126)
            frame.append(UInt8(count >> 8))
            frame.append(UInt8(count & 0xff))
        } else {
            frame.append(0x80 | 127)
            for shift in stride(from: 56, through: 0, by: -8) {
                frame.append(UInt8((UInt64(count) >> UInt64(shift)) & 0xff))
            }
        }
        let mask = MadWSProxyProtocol.randomBytes(4)
        frame.append(contentsOf: mask)
        var body = [UInt8](payload)
        for i in 0 ..< body.count {
            body[i] ^= mask[i % 4]
        }
        frame.append(contentsOf: body)
        connection.send(content: Data(frame), completion: .contentProcessed({ [weak self] error in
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
        self.timeoutWork?.cancel()
        self.connection?.cancel()
        self.connection = nil
        let onClose = self.onClose
        self.onClose = nil
        onClose?()
    }
}

enum MadCloudflareDomains {
    private static let encoded = ["virkgj.com", "vmmzovy.com", "mkuosckvso.com", "zaewayzmplad.com", "twdmbzcm.com", "awzwsldi.com", "clngqrflngqin.com", "tjacxbqtj.com", "bxaxtxmrw.com", "dmohrsgmohcrwb.com", "vwbmtmoi.com", "khgrre.com", "ulihssf.com", "tmhqsdqmfpmk.com", "xwuwoqbm.com", "orgcnunpj.com", "zhkuldz.com", "zypoljnslxa.com", "efabnxaowuzs.com", "zaftuzsftqdq.com"]
    private static let listUrl = URL(string: "https://raw.githubusercontent.com/Flowseal/tg-ws-proxy/main/.github/cfproxy-domains.txt")!
    private static let cacheKey = "mad.wsproxy.cfDomains"
    private static let fetchedAtKey = "mad.wsproxy.cfDomainsFetchedAt"
    private static let lock = NSLock()
    private static var preferred: [Int: String] = [:]

    static func decode(_ value: String) -> String {
        guard value.hasSuffix(".com") else {
            return value
        }
        let prefix = String(value.dropLast(4))
        let shift = prefix.filter { $0.isLetter }.count
        var result = ""
        for scalar in prefix.unicodeScalars {
            let v = scalar.value
            if v >= 97 && v <= 122 {
                result.unicodeScalars.append(UnicodeScalar(UInt8((Int(v) - 97 - shift % 26 + 26) % 26 + 97)))
            } else if v >= 65 && v <= 90 {
                result.unicodeScalars.append(UnicodeScalar(UInt8((Int(v) - 65 - shift % 26 + 26) % 26 + 65)))
            } else {
                result.unicodeScalars.append(scalar)
            }
        }
        return result + ".co.uk"
    }

    static func isValid(_ domain: String) -> Bool {
        let labels = domain.split(separator: ".", omittingEmptySubsequences: false)
        guard domain.count <= 253, labels.count >= 2 else {
            return false
        }
        for label in labels {
            guard !label.isEmpty, label.count <= 63, label.first != "-", label.last != "-", label.allSatisfy({ ($0.isASCII && ($0.isLetter || $0.isNumber)) || $0 == "-" }) else {
                return false
            }
        }
        return labels.last.map { $0.count >= 2 && $0.contains(where: { $0.isLetter }) } ?? false
    }

    static var domains: [String] {
        if let cached = UserDefaults.standard.stringArray(forKey: cacheKey), cached.count >= 3 {
            return cached
        }
        return encoded.map(decode)
    }

    static func ordered(dc: Int) -> [String] {
        let all = domains
        lock.lock()
        let current = preferred[dc]
        lock.unlock()
        var result: [String] = []
        if let current, all.contains(current) {
            result.append(current)
        }
        result.append(contentsOf: all.filter { $0 != current }.shuffled())
        return result
    }

    static func remember(dc: Int, domain: String) {
        lock.lock()
        preferred[dc] = domain
        lock.unlock()
    }

    static func refreshIfNeeded(session: URLSession) {
        let fetchedAt = UserDefaults.standard.double(forKey: fetchedAtKey)
        if Date().timeIntervalSince1970 - fetchedAt < 12 * 60 * 60 {
            return
        }
        var components = URLComponents(url: listUrl, resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "r", value: String(Int.random(in: 1000000 ..< 9999999)))]
        guard let url = components?.url else {
            return
        }
        var request = URLRequest(url: url)
        request.setValue("tg-ws-proxy", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 10.0
        session.dataTask(with: request) { data, response, _ in
            guard let data, (response as? HTTPURLResponse)?.statusCode == 200, let text = String(data: data, encoding: .utf8) else {
                return
            }
            var seen = Set<String>()
            var list: [String] = []
            for line in text.split(whereSeparator: \.isNewline) {
                let item = line.trimmingCharacters(in: .whitespaces)
                if item.isEmpty || item.hasPrefix("#") {
                    continue
                }
                let domain = decode(item).lowercased()
                if isValid(domain), !seen.contains(domain) {
                    seen.insert(domain)
                    list.append(domain)
                }
            }
            if list.count >= 3 {
                UserDefaults.standard.set(list, forKey: cacheKey)
                UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: fetchedAtKey)
            }
        }.resume()
    }
}
