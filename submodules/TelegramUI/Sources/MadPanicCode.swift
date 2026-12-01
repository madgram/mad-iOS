import Foundation
import SwiftSignalKit
import TelegramCore
import AccountContext
import TelegramUIPreferences
import MadLockUI

enum MadPanicCode {
    static func attach(context: AccountContext) {
        let sharedContext = context.sharedContext
        MadPanicHook.check = { code in
            return MadLock.verifyPanic(code)
        }
        MadPanicHook.trigger = { [weak sharedContext] in
            guard let sharedContext else {
                return
            }
            let keep = MadPanicHook.keepAccounts.current
            let _ = (sharedContext.activeAccountContexts
            |> take(1)
            |> deliverOnMainQueue).start(next: { accounts in
                for (_, accountContext, _) in accounts.accounts where !keep.contains(accountContext.account.peerId.toInt64()) {
                    let _ = logoutFromAccount(id: accountContext.account.id, accountManager: sharedContext.accountManager, alreadyLoggedOutRemotely: false).start()
                }
            })
        }
    }
}
