import Foundation
import UIKit
import Display
import AccountContext
import TelegramCore
import TelegramPresentationData
import MadProfileLinksCore

public enum MadReportFlow {
    public static func start(context: AccountContext, controller: ViewController, targetPeerId: EnginePeer.Id, accounts: [MadLinksAccount]) {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let strings = presentationData.strings.localFeatures.more.accounts
        if accounts.count > 1 {
            let sheet = ActionSheetController(presentationData: presentationData)
            var items: [ActionSheetItem] = [ActionSheetTextItem(title: strings.reportWhich)]
            for account in accounts {
                let title = "\(MadLinksPlatformInfo.name(account.platform)) · \(account.title)"
                items.append(ActionSheetButtonItem(title: title, color: .accent, action: { [weak sheet, weak controller] in
                    sheet?.dismissAnimated()
                    if let controller {
                        self.askReason(context: context, controller: controller, targetPeerId: targetPeerId, accountId: account.id)
                    }
                }))
            }
            items.append(ActionSheetButtonItem(title: strings.reportAll, color: .accent, action: { [weak sheet, weak controller] in
                sheet?.dismissAnimated()
                if let controller {
                    self.askReason(context: context, controller: controller, targetPeerId: targetPeerId, accountId: nil)
                }
            }))
            sheet.setItemGroups([
                ActionSheetItemGroup(items: items),
                ActionSheetItemGroup(items: [
                    ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak sheet] in
                        sheet?.dismissAnimated()
                    })
                ])
            ])
            controller.present(sheet, in: .window(.root))
        } else {
            self.askReason(context: context, controller: controller, targetPeerId: targetPeerId, accountId: accounts.first?.id)
        }
    }

    private static func askReason(context: AccountContext, controller: ViewController, targetPeerId: EnginePeer.Id, accountId: String?) {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let strings = presentationData.strings.localFeatures.more.accounts
        let reasons: [(String, String)] = [
            ("spam", strings.reportSpam),
            ("offensive", strings.reportOffensive),
            ("impersonation", strings.reportImpersonation),
            ("other", strings.reportOther)
        ]
        let sheet = ActionSheetController(presentationData: presentationData)
        var items: [ActionSheetItem] = [ActionSheetTextItem(title: strings.reportReason)]
        for (reason, title) in reasons {
            items.append(ActionSheetButtonItem(title: title, color: .destructive, action: { [weak sheet, weak controller] in
                sheet?.dismissAnimated()
                guard let controller else {
                    return
                }
                self.send(context: context, controller: controller, targetPeerId: targetPeerId, accountId: accountId, reason: reason)
            }))
        }
        sheet.setItemGroups([
            ActionSheetItemGroup(items: items),
            ActionSheetItemGroup(items: [
                ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak sheet] in
                    sheet?.dismissAnimated()
                })
            ])
        ])
        controller.present(sheet, in: .window(.root))
    }

    private static func send(context: AccountContext, controller: ViewController, targetPeerId: EnginePeer.Id, accountId: String?, reason: String) {
        let strings = context.sharedContext.currentPresentationData.with { $0 }.strings.localFeatures.more.accounts
        let api = MadLinksAPI(context: context)
        Task { @MainActor [weak controller] in
            do {
                try await api.report(targetPeerId: targetPeerId, accountId: accountId, reason: reason)
                if let controller {
                    MadLinksUI.toast(controller, context: context, text: strings.reportSent)
                }
            } catch {
                if let controller {
                    MadLinksUI.toast(controller, context: context, text: MadLinksUI.errorText(error, strings: strings))
                }
            }
        }
    }
}
