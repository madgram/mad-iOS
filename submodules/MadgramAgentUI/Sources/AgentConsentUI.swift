import Foundation
import UIKit
import Display
import AccountContext
import TelegramPresentationData
import PresentationDataUtils
import MadgramAgent

enum AgentConsentUI {
    static func request(context: AccountContext, present: @escaping (ViewController) -> Void, completion: @escaping (Bool) -> Void) {
        let settings = AgentSettingsStore.shared.current
        if AgentConsent.isGranted(settings) {
            completion(true)
            return
        }
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let strings = AgentStrings(languageCode: presentationData.strings.baseLanguageCode)
        let provider = strings.providerTitle(settings.provider)
        let alert = textAlertController(context: context, title: strings.consentTitle, text: strings.consentText(provider, AgentConsent.host(settings)), actions: [
            TextAlertAction(type: .defaultAction, title: strings.consentAccept, action: {
                AgentConsent.grant(settings)
                completion(true)
            }),
            TextAlertAction(type: .genericAction, title: strings.consentMore, action: {
                context.sharedContext.applicationBindings.openUrl("https://b.mad.tg/privacy")
                completion(false)
            }),
            TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {
                completion(false)
            })
        ], actionLayout: .vertical)
        present(alert)
    }

    static func confirmRevoke(context: AccountContext, present: @escaping (ViewController) -> Void) {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let strings = AgentStrings(languageCode: presentationData.strings.baseLanguageCode)
        let alert = textAlertController(context: context, title: nil, text: strings.consentRevokeConfirm, actions: [
            TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {}),
            TextAlertAction(type: .destructiveAction, title: strings.consentRevoke, action: {
                AgentConsent.revokeAll()
            })
        ])
        present(alert)
    }
}
