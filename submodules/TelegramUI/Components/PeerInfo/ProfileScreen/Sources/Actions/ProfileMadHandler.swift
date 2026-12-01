import Foundation
import UIKit
import Display
import TelegramCore
import AccountContext
import ProfileModel
import MadProfileLinks
import MadProfileLinksCore

final class ProfileMadHandler: ProfileActionHandler {
    private let environment: ProfileActionEnvironment

    init(environment: ProfileActionEnvironment) {
        self.environment = environment
    }

    func perform(_ action: ProfileAction, source: ProfileActionSource) -> Bool {
        let context = self.environment.context
        switch action {
        case let .madOpenUrl(url):
            MadLinksUI.openUrl(context: context, url: url, navigationController: self.environment.navigationController)
        case .madOpenAccounts:
            self.environment.push(madAccountsController(context: context))
        case .madOpenAccountsList:
            let accounts = self.visibleAccounts()
            if !accounts.isEmpty {
                self.environment.push(madProfileAccountsListController(context: context, accounts: accounts))
            }
        case .madReport:
            guard let controller = self.environment.viewController, let peerId = self.environment.data?.peer?.id else {
                return true
            }
            MadReportFlow.start(context: context, controller: controller, targetPeerId: peerId, accounts: self.visibleAccounts())
        default:
            return false
        }
        return true
    }

    private func visibleAccounts() -> [MadLinksAccount] {
        guard let peerId = self.environment.data?.peer?.id else {
            return []
        }
        return MadLinksCache.shared.profile(accountPeerId: self.environment.context.account.peerId, peerId: peerId)?.accounts.filter { $0.visible } ?? []
    }
}
