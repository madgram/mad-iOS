import Foundation
import Display
import AccountContext
import TelegramPresentationData
import TelegramUIPreferences
import PresentationDataUtils
import AlertUI
import MadgramText

var madLeakCheckBypassed = false

func madLeakGuardFindings(_ text: String) -> [MadSecretKind] {
    let settings = InterfaceTuningSettingsStore.shared.cached
    guard settings.leakGuard, !madLeakCheckBypassed else {
        return []
    }
    var kinds = Set<MadSecretKind>()
    if settings.sub(.leakTokens) {
        kinds.insert(.token)
    }
    if settings.sub(.leakPasswords) {
        kinds.insert(.password)
    }
    if settings.sub(.leakCards) {
        kinds.insert(.card)
    }
    if settings.sub(.leakSeeds) {
        kinds.insert(.seed)
    }
    return MadSecretScanner.scan(text, kinds: kinds)
}

func madLeakWarningController(context: AccountContext, kinds: [MadSecretKind], send: @escaping () -> Void) -> ViewController {
    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
    let pack = presentationData.strings.localFeatures.more.pack
    let names = kinds.map { kind -> String in
        switch kind {
        case .token:
            return pack.leakTokens
        case .password:
            return pack.leakPasswords
        case .card:
            return pack.leakCards
        case .seed:
            return pack.leakSeeds
        }
    }
    return textAlertController(context: context, title: pack.leakTitle, text: pack.leakText(names.joined(separator: ", ").lowercased()), actions: [
        TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {}),
        TextAlertAction(type: .destructiveAction, title: pack.leakSend, action: {
            send()
        })
    ])
}
