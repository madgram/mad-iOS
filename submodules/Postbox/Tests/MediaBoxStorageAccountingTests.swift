import Foundation
import XCTest
import SwiftSignalKit
@testable import Postbox

final class MediaBoxStorageAccountingTests: XCTestCase {
    private static let tempBoxInitialized: Bool = {
        TempBox.initializeShared(basePath: NSTemporaryDirectory() + "MediaBoxStorageAccountingTests-TempBox", processType: "tests", launchSpecificId: Int64(Date().timeIntervalSince1970 * 1000))
        return true
    }()

    private static let megabyte: Int64 = 1024 * 1024
    private let contentType: UInt8 = 2

    private var basePath: String!
    private var mediaBox: MediaBox!

    override func setUp() {
        super.setUp()
        XCTAssertTrue(MediaBoxStorageAccountingTests.tempBoxInitialized)
        self.basePath = NSTemporaryDirectory() + "MediaBoxStorageAccountingTests-" + UUID().uuidString
        try? FileManager.default.createDirectory(atPath: self.basePath, withIntermediateDirectories: true)
        self.mediaBox = MediaBox(basePath: self.basePath, isMainProcess: false)
    }

    override func tearDown() {
        self.mediaBox.dataQueue.sync {}
        for storageBox in [self.mediaBox.storageBox, self.mediaBox.cacheStorageBox] {
            let semaphore = DispatchSemaphore(value: 0)
            let disposable = storageBox.get(ids: []).start(completed: {
                semaphore.signal()
            })
            let _ = semaphore.wait(timeout: .now() + 10.0)
            disposable.dispose()
        }
        self.mediaBox = nil
        let _ = try? FileManager.default.removeItem(atPath: self.basePath)
        super.tearDown()
    }

    private func path(_ name: String) -> String {
        return self.basePath + "/" + name
    }

    private func writeFile(_ name: String, offset: UInt64, length: Int) {
        let path = self.path(name)
        if !FileManager.default.fileExists(atPath: path) {
            XCTAssertTrue(FileManager.default.createFile(atPath: path, contents: nil))
        }
        let handle = FileHandle(forWritingAtPath: path)!
        handle.seek(toFileOffset: offset)
        handle.write(Data(repeating: 7, count: length))
        handle.synchronizeFile()
        handle.closeFile()
    }

    private func register(_ id: String, size: Int64) {
        let storageId = id.data(using: .utf8)!
        self.mediaBox.storageBox.add(reference: StorageBox.Reference(peerId: 1, messageNamespace: 0, messageId: 1), to: storageId, contentType: self.contentType)
        self.mediaBox.storageBox.update(id: storageId, size: size)
    }

    private func storedSizes() -> [String: Int64] {
        var result: [String: Int64] = [:]
        var nextId: Data?
        repeat {
            let semaphore = DispatchSemaphore(value: 0)
            var batch: (items: [(id: Data, size: Int64)], nextStartId: Data?) = ([], nil)
            let disposable = self.mediaBox.storageBox.enumerateItemSizes(startingWith: nextId, limit: 1000).start(next: { value in
                batch = value
                semaphore.signal()
            })
            XCTAssertEqual(semaphore.wait(timeout: .now() + 10.0), .success)
            disposable.dispose()
            for (id, size) in batch.items {
                result[String(data: id, encoding: .utf8)!] = size
            }
            nextId = batch.nextStartId
        } while nextId != nil
        return result
    }

    private func totalContentSize() -> Int64 {
        let semaphore = DispatchSemaphore(value: 0)
        var result: Int64 = -1
        let disposable = self.mediaBox.storageBox.getAllStats().start(next: { stats in
            result = stats.total.contentTypes.values.reduce(0, { $0 + $1.size })
            semaphore.signal()
        })
        XCTAssertEqual(semaphore.wait(timeout: .now() + 10.0), .success)
        disposable.dispose()
        return result
    }

    private func wait(_ signal: Signal<Never, NoError>) {
        let semaphore = DispatchSemaphore(value: 0)
        let disposable = signal.start(completed: {
            semaphore.signal()
        })
        XCTAssertEqual(semaphore.wait(timeout: .now() + 20.0), .success)
        disposable.dispose()
    }

    func testAllocatedSizeOfAPartialFileIsItsWrittenBytesNotABlockSizeMultiple() {
        self.writeFile("dense_partial", offset: 0, length: Int(MediaBoxStorageAccountingTests.megabyte))

        let size = self.mediaBox.fileSizeForId(MediaResourceId("dense"))

        XCTAssertGreaterThanOrEqual(size, MediaBoxStorageAccountingTests.megabyte)
        XCTAssertLessThan(size, MediaBoxStorageAccountingTests.megabyte + MediaBoxStorageAccountingTests.megabyte / 4)
    }

    func testASparsePartialFileIsIndexedByItsWrittenBytesNotItsLogicalLength() {
        self.writeFile("sparse_partial", offset: UInt64(512 * MediaBoxStorageAccountingTests.megabyte), length: 64 * 1024)

        let semaphore = DispatchSemaphore(value: 0)
        let disposable = self.mediaBox.updateResourceIndex(otherResourceContentType: 0, lowImpact: false, completion: {
            semaphore.signal()
        })
        XCTAssertEqual(semaphore.wait(timeout: .now() + 20.0), .success)
        disposable.dispose()

        let stored = self.storedSizes()["sparse"]
        XCTAssertNotNil(stored)
        XCTAssertLessThan(stored ?? Int64.max, MediaBoxStorageAccountingTests.megabyte)
    }

    func testRemovingACachedResourceDropsItsStorageEntry() {
        self.writeFile("video", offset: 0, length: 4096)
        self.register("video", size: 4096)
        XCTAssertEqual(self.totalContentSize(), 4096)

        let semaphore = DispatchSemaphore(value: 0)
        let disposable = self.mediaBox.removeCachedResources([MediaResourceId("video")], force: true).start(completed: {
            semaphore.signal()
        })
        XCTAssertEqual(semaphore.wait(timeout: .now() + 10.0), .success)
        disposable.dispose()

        XCTAssertNil(self.storedSizes()["video"])
        XCTAssertEqual(self.totalContentSize(), 0)
    }

    func testRemovingACachedResourceWithResultDropsItsStorageEntry() {
        self.writeFile("photo", offset: 0, length: 4096)
        self.register("photo", size: 4096)

        let semaphore = DispatchSemaphore(value: 0)
        let disposable = self.mediaBox.removeCachedResourcesWithResult([MediaResourceId("photo")]).start(completed: {
            semaphore.signal()
        })
        XCTAssertEqual(semaphore.wait(timeout: .now() + 10.0), .success)
        disposable.dispose()

        XCTAssertNil(self.storedSizes()["photo"])
        XCTAssertEqual(self.totalContentSize(), 0)
    }

    func testMovingResourceDataMovesItsStorageEntry() {
        self.writeFile("local", offset: 0, length: 8192)
        self.mediaBox.storageBox.update(id: "local".data(using: .utf8)!, size: 8192)

        self.mediaBox.moveResourceData(from: MediaResourceId("local"), to: MediaResourceId("cloud"), synchronous: true)

        let stored = self.storedSizes()
        XCTAssertNil(stored["local"])
        XCTAssertEqual(stored["cloud"], 8192)
        XCTAssertEqual(self.totalContentSize(), 8192)
    }

    func testRevalidationCorrectsInflatedSizesAndDropsEntriesWithoutFiles() {
        self.writeFile("present", offset: 0, length: 4096)
        self.register("present", size: 12 * 1024 * MediaBoxStorageAccountingTests.megabyte)
        self.register("gone", size: 5 * MediaBoxStorageAccountingTests.megabyte)

        self.wait(self.mediaBox.revalidateStorageSizes(lowImpact: false))

        let stored = self.storedSizes()
        XCTAssertEqual(stored["present"], 4096)
        XCTAssertNil(stored["gone"])
        XCTAssertEqual(self.totalContentSize(), 4096)
    }
}
