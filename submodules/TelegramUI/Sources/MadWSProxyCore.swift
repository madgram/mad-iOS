import Foundation
import CommonCrypto
import CryptoKit

final class MadAESCTR {
    private let cryptor: CCCryptorRef
    private var counter: [UInt8]
    private var keystream: [UInt8] = []
    private var keystreamOffset = 0

    init?(key: Data, iv: Data) {
        guard key.count == 32, iv.count == 16 else {
            return nil
        }
        var ref: CCCryptorRef?
        let status = key.withUnsafeBytes { keyBytes in
            CCCryptorCreate(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES), CCOptions(kCCOptionECBMode), keyBytes.baseAddress, key.count, nil, &ref)
        }
        guard status == CCCryptorStatus(kCCSuccess), let ref else {
            return nil
        }
        self.cryptor = ref
        self.counter = [UInt8](iv)
    }

    deinit {
        CCCryptorRelease(self.cryptor)
    }

    private func refill(minimum: Int) {
        let blocks = max(1, (minimum + 15) / 16)
        var input = [UInt8](repeating: 0, count: blocks * 16)
        for block in 0 ..< blocks {
            for i in 0 ..< 16 {
                input[block * 16 + i] = self.counter[i]
            }
            var index = 15
            while index >= 0 {
                self.counter[index] &+= 1
                if self.counter[index] != 0 {
                    break
                }
                index -= 1
            }
        }
        var output = [UInt8](repeating: 0, count: input.count)
        var moved = 0
        _ = CCCryptorUpdate(self.cryptor, input, input.count, &output, output.count, &moved)
        self.keystream = Array(self.keystream[self.keystreamOffset...]) + output
        self.keystreamOffset = 0
    }

    func update(_ data: Data) -> Data {
        if data.isEmpty {
            return data
        }
        let available = self.keystream.count - self.keystreamOffset
        if available < data.count {
            self.refill(minimum: data.count - available)
        }
        var result = [UInt8](data)
        for i in 0 ..< result.count {
            result[i] ^= self.keystream[self.keystreamOffset + i]
        }
        self.keystreamOffset += result.count
        if self.keystreamOffset > 4096 {
            self.keystream.removeFirst(self.keystreamOffset)
            self.keystreamOffset = 0
        }
        return Data(result)
    }
}

enum MadWSProxyProtocol {
    static let handshakeLength = 64
    static let skipLength = 8
    static let prekeyLength = 32
    static let ivLength = 16
    static let protoTagPosition = 56
    static let dcIndexPosition = 60

    static let tagAbridged: [UInt8] = [0xef, 0xef, 0xef, 0xef]
    static let tagIntermediate: [UInt8] = [0xee, 0xee, 0xee, 0xee]
    static let tagSecure: [UInt8] = [0xdd, 0xdd, 0xdd, 0xdd]

    struct Handshake {
        let dc: Int
        let isMedia: Bool
        let protoTag: [UInt8]
        let prekeyAndIv: Data
    }

    static func sha256(_ data: Data) -> Data {
        return Data(SHA256.hash(data: data))
    }

    static func parseHandshake(_ handshake: Data, secret: Data) -> Handshake? {
        guard handshake.count == handshakeLength else {
            return nil
        }
        let bytes = [UInt8](handshake)
        let prekeyAndIv = Data(bytes[skipLength ..< skipLength + prekeyLength + ivLength])
        let prekey = prekeyAndIv.prefix(prekeyLength)
        let iv = prekeyAndIv.suffix(ivLength)
        guard let decryptor = MadAESCTR(key: sha256(prekey + secret), iv: iv) else {
            return nil
        }
        let decrypted = [UInt8](decryptor.update(handshake))
        let tag = Array(decrypted[protoTagPosition ..< protoTagPosition + 4])
        guard tag == tagAbridged || tag == tagIntermediate || tag == tagSecure else {
            return nil
        }
        let dcIndex = Int(Int16(bitPattern: UInt16(decrypted[dcIndexPosition]) | (UInt16(decrypted[dcIndexPosition + 1]) << 8)))
        return Handshake(dc: abs(dcIndex), isMedia: dcIndex < 0, protoTag: tag, prekeyAndIv: prekeyAndIv)
    }

    static func makeRelayInit(protoTag: [UInt8], dcIndex: Int, random: () -> [UInt8] = { randomBytes(64) }) -> Data {
        var raw: [UInt8]
        while true {
            raw = random()
            let start = Array(raw[0 ..< 4])
            let reservedStarts: [[UInt8]] = [[0x48, 0x45, 0x41, 0x44], [0x50, 0x4f, 0x53, 0x54], [0x47, 0x45, 0x54, 0x20], [0xee, 0xee, 0xee, 0xee], [0xdd, 0xdd, 0xdd, 0xdd], [0x16, 0x03, 0x01, 0x02], [0x4f, 0x50, 0x54, 0x49]]
            if raw[0] == 0xef || reservedStarts.contains(start) || Array(raw[4 ..< 8]) == [0, 0, 0, 0] {
                continue
            }
            break
        }
        let key = Data(raw[skipLength ..< skipLength + prekeyLength])
        let iv = Data(raw[skipLength + prekeyLength ..< skipLength + prekeyLength + ivLength])
        guard let encryptor = MadAESCTR(key: key, iv: iv) else {
            return Data(raw)
        }
        let encrypted = [UInt8](encryptor.update(Data(raw)))
        let dcValue = UInt16(bitPattern: Int16(dcIndex))
        let tail: [UInt8] = protoTag + [UInt8(dcValue & 0xff), UInt8(dcValue >> 8)] + randomBytes(2)
        var result = raw
        for i in 0 ..< 8 {
            let keystream = encrypted[56 + i] ^ raw[56 + i]
            result[56 + i] = tail[i] ^ keystream
        }
        return Data(result)
    }

    static func randomBytes(_ count: Int) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: count)
        _ = SecRandomCopyBytes(kSecRandomDefault, count, &bytes)
        return bytes
    }

    final class CryptoContext {
        let clientDecrypt: MadAESCTR
        let clientEncrypt: MadAESCTR
        let relayEncrypt: MadAESCTR
        let relayDecrypt: MadAESCTR

        init?(clientPrekeyAndIv: Data, secret: Data, relayInit: Data) {
            let clientDecKey = MadWSProxyProtocol.sha256(clientPrekeyAndIv.prefix(32) + secret)
            let clientDecIv = clientPrekeyAndIv.suffix(16)
            let reversed = Data(clientPrekeyAndIv.reversed())
            let clientEncKey = MadWSProxyProtocol.sha256(reversed.prefix(32) + secret)
            let clientEncIv = reversed.suffix(16)
            let relayBytes = [UInt8](relayInit)
            let relayEncKey = Data(relayBytes[8 ..< 40])
            let relayEncIv = Data(relayBytes[40 ..< 56])
            let relayReversed = Data(relayBytes[8 ..< 56].reversed())
            let relayDecKey = relayReversed.prefix(32)
            let relayDecIv = relayReversed.suffix(16)
            guard let clientDecrypt = MadAESCTR(key: clientDecKey, iv: Data(clientDecIv)), let clientEncrypt = MadAESCTR(key: clientEncKey, iv: Data(clientEncIv)), let relayEncrypt = MadAESCTR(key: relayEncKey, iv: relayEncIv), let relayDecrypt = MadAESCTR(key: Data(relayDecKey), iv: Data(relayDecIv)) else {
                return nil
            }
            _ = clientDecrypt.update(Data(count: 64))
            _ = relayEncrypt.update(Data(count: 64))
            self.clientDecrypt = clientDecrypt
            self.clientEncrypt = clientEncrypt
            self.relayEncrypt = relayEncrypt
            self.relayDecrypt = relayDecrypt
        }
    }

    final class PacketSplitter {
        private let isAbridged: Bool
        private var cipher: [UInt8] = []
        private var plain: [UInt8] = []
        private var disabled = false

        init(protoTag: [UInt8]) {
            self.isAbridged = protoTag == MadWSProxyProtocol.tagAbridged
        }

        func split(cipher chunk: Data, plain plainChunk: Data) -> [Data] {
            if chunk.isEmpty {
                return []
            }
            if self.disabled {
                return [chunk]
            }
            self.cipher.append(contentsOf: chunk)
            self.plain.append(contentsOf: plainChunk)
            var parts: [Data] = []
            var offset = 0
            while offset < self.cipher.count {
                let available = self.cipher.count - offset
                guard let length = self.nextLength(offset: offset, available: available) else {
                    break
                }
                if length <= 0 {
                    parts.append(Data(self.cipher[offset...]))
                    offset = self.cipher.count
                    self.disabled = true
                    break
                }
                parts.append(Data(self.cipher[offset ..< offset + length]))
                offset += length
            }
            if offset > 0 {
                self.cipher.removeFirst(offset)
                self.plain.removeFirst(offset)
            }
            return parts
        }

        private func nextLength(offset: Int, available: Int) -> Int? {
            if self.isAbridged {
                let first = self.plain[offset]
                let headerLength: Int
                let payloadLength: Int
                if first == 0x7f || first == 0xff {
                    if available < 4 {
                        return nil
                    }
                    payloadLength = (Int(self.plain[offset + 1]) | (Int(self.plain[offset + 2]) << 8) | (Int(self.plain[offset + 3]) << 16)) * 4
                    headerLength = 4
                } else {
                    payloadLength = Int(first & 0x7f) * 4
                    headerLength = 1
                }
                if payloadLength <= 0 {
                    return 0
                }
                let total = headerLength + payloadLength
                return available < total ? nil : total
            } else {
                if available < 4 {
                    return nil
                }
                let value = UInt32(self.plain[offset]) | (UInt32(self.plain[offset + 1]) << 8) | (UInt32(self.plain[offset + 2]) << 16) | (UInt32(self.plain[offset + 3]) << 24)
                let payloadLength = Int(value & 0x7fffffff)
                if payloadLength <= 0 {
                    return 0
                }
                let total = 4 + payloadLength
                return available < total ? nil : total
            }
        }
    }

    static func webSocketHosts(dc: Int, isMedia: Bool) -> [String] {
        let effective = dc == 203 ? 2 : dc
        if isMedia {
            return ["kws\(effective)-1.web.telegram.org", "kws\(effective).web.telegram.org"]
        }
        return ["kws\(effective).web.telegram.org"]
    }

    static let directAddresses: [Int: String] = [
        1: "149.154.175.50",
        2: "149.154.167.51",
        3: "149.154.175.100",
        4: "149.154.167.91",
        5: "149.154.171.5",
        203: "91.105.192.100"
    ]
}
