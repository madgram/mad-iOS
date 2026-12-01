import CommonCrypto
import CryptoKit
import Foundation
import Security
import TelegramCore

struct MadSessionArchive: Codable {
    enum ArchiveError: Error {
        case invalidFile
        case authenticationFailed
        case unavailable
    }

    private static let header = Data("MADSESSION\u{1}".utf8)
    private static let saltLength = 16
    private static let maximumSize = 16 * 1024
    private static let iterations: UInt32 = 600_000

    let backupData: AccountBackupData
    let testingEnvironment: Bool

    static func canUsePassword(_ password: String) -> Bool {
        return password.utf8.count <= 1024 && password.trimmingCharacters(in: .whitespacesAndNewlines).count >= 12
    }

    static func read(from url: URL) throws -> Data {
        guard url.pathExtension.lowercased() == "mad" else {
            throw ArchiveError.invalidFile
        }
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        var result: Data?
        NSFileCoordinator(filePresenter: nil).coordinate(readingItemAt: url, options: [], error: nil) { fileURL in
            guard (try? fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
                  let file = try? FileHandle(forReadingFrom: fileURL) else {
                return
            }
            defer { try? file.close() }
            result = try? file.read(upToCount: self.maximumSize + 1)
        }
        guard let result, self.hasValidHeader(result) else {
            throw ArchiveError.invalidFile
        }
        return result
    }

    static func seal(backupData: AccountBackupData, testingEnvironment: Bool, password: String) throws -> Data {
        guard self.canUsePassword(password), self.isValid(backupData) else {
            throw ArchiveError.unavailable
        }
        var backupData = backupData
        backupData.notificationEncryptionKeyId = nil
        backupData.notificationEncryptionKey = nil
        backupData.additionalDatacenterKeys = [:]
        var plaintext = try JSONEncoder().encode(Self(backupData: backupData, testingEnvironment: testingEnvironment))
        defer { plaintext.resetBytes(in: 0 ..< plaintext.count) }

        var salt = Data(count: self.saltLength)
        let status = salt.withUnsafeMutableBytes { buffer in
            SecRandomCopyBytes(kSecRandomDefault, buffer.count, buffer.baseAddress!)
        }
        guard status == errSecSuccess else {
            throw ArchiveError.unavailable
        }
        let prefix = self.header + salt
        let key = try self.key(password: password, salt: salt)
        guard let sealed = try AES.GCM.seal(plaintext, using: key, authenticating: prefix).combined else {
            throw ArchiveError.unavailable
        }
        return prefix + sealed
    }

    static func open(_ data: Data, password: String) throws -> MadSessionArchive {
        guard self.hasValidHeader(data) else {
            throw ArchiveError.invalidFile
        }
        guard self.canUsePassword(password) else {
            throw ArchiveError.authenticationFailed
        }
        let prefix = data.prefix(self.header.count + self.saltLength)
        let key = try self.key(password: password, salt: Data(prefix.suffix(self.saltLength)))
        let sealed = try AES.GCM.SealedBox(combined: data.dropFirst(prefix.count))
        guard var plaintext = try? AES.GCM.open(sealed, using: key, authenticating: prefix) else {
            throw ArchiveError.authenticationFailed
        }
        defer { plaintext.resetBytes(in: 0 ..< plaintext.count) }
        guard let archive = try? JSONDecoder().decode(Self.self, from: plaintext),
              self.isValid(archive.backupData),
              archive.backupData.additionalDatacenterKeys.isEmpty,
              archive.backupData.notificationEncryptionKey == nil,
              archive.backupData.notificationEncryptionKeyId == nil else {
            throw ArchiveError.invalidFile
        }
        return archive
    }

    private static func hasValidHeader(_ data: Data) -> Bool {
        return data.count > self.header.count + self.saltLength + 28 && data.count <= self.maximumSize && data.starts(with: self.header)
    }

    static func isValid(_ backupData: AccountBackupData) -> Bool {
        guard (1 ... 10).contains(backupData.masterDatacenterId),
              backupData.peerId > 0,
              backupData.peerId >> 59 == 0,
              EnginePeer.Id(backupData.peerId).namespace == Namespaces.Peer.CloudUser,
              backupData.masterDatacenterKey.count == 256 else {
            return false
        }
        let digest = Insecure.SHA1.hash(data: backupData.masterDatacenterKey)
        return withUnsafeBytes(of: backupData.masterDatacenterKeyId.littleEndian) { keyId in
            digest.suffix(8).elementsEqual(keyId)
        }
    }

    private static func key(password: String, salt: Data) throws -> SymmetricKey {
        var passwordBytes = Data(password.precomposedStringWithCanonicalMapping.utf8)
        defer { passwordBytes.resetBytes(in: 0 ..< passwordBytes.count) }
        var key = Data(count: 32)
        defer { key.resetBytes(in: 0 ..< key.count) }
        let status = passwordBytes.withUnsafeBytes { password in
            salt.withUnsafeBytes { salt in
                key.withUnsafeMutableBytes { key in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        password.baseAddress!.assumingMemoryBound(to: Int8.self), password.count,
                        salt.baseAddress!.assumingMemoryBound(to: UInt8.self), salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), self.iterations,
                        key.baseAddress!.assumingMemoryBound(to: UInt8.self), key.count
                    )
                }
            }
        }
        guard status == kCCSuccess else {
            throw ArchiveError.unavailable
        }
        return SymmetricKey(data: key)
    }
}
