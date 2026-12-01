import Foundation
import SwiftSignalKit
import TelegramCore
import AccountContext
import TelegramUIPreferences

final class MadHiddenFolders {
    private static var instances: [Int64: MadHiddenFolders] = [:]

    static func attach(context: AccountContext) {
        let key = context.account.peerId.toInt64()
        if let current = MadHiddenFolders.instances[key], current.context === context {
            return
        }
        MadHiddenFolders.instances[key] = MadHiddenFolders(context: context)
    }

    private let context: AccountContext
    private var storeDisposable: Disposable?
    private var hiddenDisposable: Disposable?
    private var currentIds = Set<Int32>()

    private init(context: AccountContext) {
        self.context = context
        let key = context.account.peerId.toInt64()
        self.storeDisposable = (MadStores.hiddenFolders.signal()
        |> map { value -> Set<Int32> in
            return value[key] ?? []
        }
        |> distinctUntilChanged
        |> deliverOnMainQueue).start(next: { [weak self] ids in
            self?.apply(ids)
        })
    }

    deinit {
        self.storeDisposable?.dispose()
        self.hiddenDisposable?.dispose()
    }

    private func apply(_ ids: Set<Int32>) {
        guard ids != self.currentIds else {
            return
        }
        self.currentIds = ids
        self.hiddenDisposable?.dispose()
        self.hiddenDisposable = ids.isEmpty ? nil : self.context.account.viewTracker.addHiddenChatListFilterIds(Array(ids))
    }
}
