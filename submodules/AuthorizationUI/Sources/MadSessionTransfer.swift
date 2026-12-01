import AccountContext
import AccountUtils
import Foundation
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import UIKit
import UniformTypeIdentifiers

public func presentMadSessionExport(context: AccountContext, from controller: UIViewController) {
    MadSessionTransfer(context: context.sharedContext, controller: controller).beginExport(context: context)
}

public func presentMadSessionImport(context: SharedAccountContext, from controller: UIViewController, authAccountId: AccountRecordId? = nil) {
    MadSessionTransfer(context: context, controller: controller).beginImport(authAccountId: authAccountId)
}

private final class MadSessionTransfer {
    private let context: SharedAccountContext
    private weak var controller: UIViewController?
    private let strings: PresentationStrings
    private let text: MadgramSessionStrings

    init(context: SharedAccountContext, controller: UIViewController) {
        self.context = context
        self.controller = controller
        self.strings = context.currentPresentationData.with { $0 }.strings
        self.text = self.strings.localFeatures.sessions
    }

    func beginExport(context: AccountContext) {
        let alert = UIAlertController(title: self.text.warningTitle, message: nil, preferredStyle: .alert)
        let warning = MadSessionExportWarning(alert: alert, text: self.text)
        alert.addAction(UIAlertAction(title: self.strings.Common_Cancel, style: .cancel, handler: { _ in
            warning.stop()
        }))
        let proceed = UIAlertAction(title: self.strings.Common_Next, style: .default, handler: { [weak alert] _ in
            let canContinue = warning.canContinue
            warning.stop()
            guard canContinue else {
                return
            }
            self.afterDismissal(of: alert) {
                self.requestPassword(exporting: true) { password in
                    self.export(context: context, password: password)
                }
            }
        })
        alert.addAction(proceed)
        warning.proceed = proceed
        warning.reset()
        self.present(alert, completion: { warning.start() })
    }

    func beginImport(authAccountId: AccountRecordId?) {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data], asCopy: false)
        MadSessionPickerDelegate.attach(to: picker) { [weak picker] url in
            guard let url else {
                return
            }
            self.afterDismissal(of: picker) {
                self.perform({ try MadSessionArchive.read(from: url) }) { result in
                    switch result {
                    case let .success(data):
                        self.importFile(data, authAccountId: authAccountId)
                    case .failure:
                        self.showError(self.text.invalidFile)
                    }
                }
            }
        }
        self.present(picker)
    }

    private func export(context: AccountContext, password: String) {
        let account = context.account
        let _ = (context.engine.accountData.sessionBackupData()
        |> take(1)
        |> deliverOnMainQueue).startStandalone(next: { backup in
            guard let backup, backup.peerId == account.peerId.toInt64(), MadSessionArchive.isValid(backup) else {
                self.showError(self.text.exportUnavailable)
                return
            }
            self.perform({
                let data = try MadSessionArchive.seal(backupData: backup, testingEnvironment: account.testingEnvironment, password: password)
                let files = FileManager.default
                let directory = files.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
                let url = directory.appendingPathComponent("mad-session.mad")
                try files.createDirectory(at: directory, withIntermediateDirectories: false)
                do {
                    try data.write(to: url, options: [.atomic, .completeFileProtection])
                    return url
                } catch {
                    try? files.removeItem(at: directory)
                    throw error
                }
            }) { result in
                switch result {
                case let .success(url):
                    let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
                    MadSessionPickerDelegate.attach(to: picker, cleanup: {
                        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
                    }, completion: { _ in })
                    self.present(picker)
                case .failure:
                    self.showError(self.text.exportFailed)
                }
            }
        })
    }

    private func importFile(_ data: Data, authAccountId: AccountRecordId?, error: String? = nil) {
        self.requestPassword(exporting: false, error: error) { password in
            self.perform({ try MadSessionArchive.open(data, password: password) }) { result in
                switch result {
                case let .success(archive):
                    self.addAccount(archive, authAccountId: authAccountId)
                case .failure(MadSessionArchive.ArchiveError.authenticationFailed):
                    self.importFile(data, authAccountId: authAccountId, error: self.text.incorrectPassword)
                case .failure:
                    self.showError(self.text.invalidFile)
                }
            }
        }
    }

    private func addAccount(_ archive: MadSessionArchive, authAccountId: AccountRecordId?) {
        guard self.controller?.viewIfLoaded?.window != nil else {
            return
        }
        let peerId = EnginePeer.Id(archive.backupData.peerId)
        let manager = self.context.accountManager
        let _ = (self.context.activeAccountContexts
        |> take(1)
        |> mapToSignal { _, accounts, _ -> Signal<String?, NoError> in
            return manager.transaction { transaction in
                if let authAccountId, transaction.getCurrentAuth()?.id != authAccountId {
                    return self.text.importInterrupted
                }
                let records = transaction.getRecords().filter { record in
                    return !record.attributes.contains { attribute in
                        if case .loggedOut = attribute {
                            return true
                        }
                        return false
                    }
                }
                let alreadyLoaded = accounts.contains { _, context, _ in
                    return context.account.peerId == peerId && context.account.testingEnvironment == archive.testingEnvironment
                }
                let alreadyStored = records.contains { record in
                    let isTest = record.attributes.contains { attribute in
                        if case let .environment(value) = attribute, value.environment == .test {
                            return true
                        }
                        return false
                    }
                    return isTest == archive.testingEnvironment && record.attributes.contains { attribute in
                        if case let .backupData(value) = attribute {
                            return value.data?.peerId == archive.backupData.peerId
                        }
                        return false
                    }
                }
                guard !alreadyLoaded, !alreadyStored else {
                    return self.text.duplicateAccount
                }
                guard records.count < maximumNumberOfAccounts else {
                    return self.text.accountLimit
                }
                let lastSortOrder = records.lazy.flatMap(\.attributes).compactMap { attribute -> Int32? in
                    if case let .sortOrder(value) = attribute {
                        return value.order
                    }
                    return nil
                }.max() ?? 0
                let sortOrder = Int32(clamping: Int64(lastSortOrder) + 1)
                let id = transaction.createRecord([
                    .environment(AccountEnvironmentAttribute(environment: archive.testingEnvironment ? .test : .production)),
                    .sortOrder(AccountSortOrderAttribute(order: sortOrder)),
                    .backupData(AccountBackupDataAttribute(data: archive.backupData))
                ])
                transaction.setCurrentId(id)
                if authAccountId != nil {
                    transaction.removeAuth()
                }
                return nil
            }
        }
        |> deliverOnMainQueue).startStandalone(next: { error in
            if let error {
                self.showError(error)
            }
        })
    }

    private func requestPassword(exporting: Bool, error: String? = nil, completion: @escaping (String) -> Void) {
        let help = exporting ? self.text.exportPasswordText : self.text.importPasswordText
        let message = error.map { $0 + "\n\n" + help } ?? help
        let alert = UIAlertController(title: exporting ? self.text.export : self.text.import, message: message, preferredStyle: .alert)
        let submit = UIAlertAction(title: exporting ? self.strings.Common_Save : self.strings.Common_Next, style: .default, handler: { [weak alert] _ in
            guard let alert, let password = alert.textFields?.first?.text else {
                return
            }
            alert.textFields?.forEach { $0.text = nil }
            self.afterDismissal(of: alert) { completion(password) }
        })
        let update = UIAction { [weak alert, weak submit] _ in
            let password = alert?.textFields?.first?.text ?? ""
            submit?.isEnabled = MadSessionArchive.canUsePassword(password) && (!exporting || alert?.textFields?.last?.text == password)
        }
        for placeholder in exporting ? [self.text.password, self.text.repeatPassword] : [self.text.password] {
            alert.addTextField { field in
                field.placeholder = placeholder
                field.isSecureTextEntry = true
                field.autocapitalizationType = .none
                field.autocorrectionType = .no
                field.addAction(update, for: .editingChanged)
            }
        }
        alert.addAction(UIAlertAction(title: self.strings.Common_Cancel, style: .cancel))
        submit.isEnabled = false
        alert.addAction(submit)
        self.present(alert)
    }

    private func showError(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: self.strings.Common_OK, style: .default))
        self.present(alert)
    }

    private func present(_ modal: UIViewController, completion: (() -> Void)? = nil) {
        guard let window = self.controller?.viewIfLoaded?.window,
              let root = window.rootViewController, root.presentedViewController == nil else {
            return
        }
        self.controller?.view.endEditing(true)
        root.present(modal, animated: true, completion: completion)
    }

    private func afterDismissal(of modal: UIViewController?, _ completion: @escaping () -> Void) {
        DispatchQueue.main.async {
            guard let modal, modal.presentingViewController != nil else {
                completion()
                return
            }
            if let coordinator = modal.transitionCoordinator, modal.isBeingDismissed,
               coordinator.animate(alongsideTransition: nil, completion: { _ in completion() }) {
                return
            }
            modal.dismiss(animated: true, completion: completion)
        }
    }

    private func perform<T>(_ work: @escaping () throws -> T, completion: @escaping (Result<T, Error>) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result(catching: work)
            DispatchQueue.main.async { completion(result) }
        }
    }
}

private final class MadSessionExportWarning {
    private static let duration = 10
    private weak var alert: UIAlertController?
    private let text: MadgramSessionStrings
    private var timer: Foundation.Timer?
    private var inactiveObserver: NSObjectProtocol?
    private var deadline: TimeInterval?
    private var lastRemaining: Int?
    weak var proceed: UIAlertAction?

    init(alert: UIAlertController, text: MadgramSessionStrings) {
        self.alert = alert
        self.text = text
    }

    deinit {
        self.stop()
    }

    var canContinue: Bool {
        guard let deadline = self.deadline, UIApplication.shared.applicationState == .active else {
            return false
        }
        return ProcessInfo.processInfo.systemUptime >= deadline
    }

    func start() {
        self.inactiveObserver = NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.reset()
        }
        self.update()
        let timer = Foundation.Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.update()
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func reset() {
        self.deadline = nil
        self.setRemaining(Self.duration)
    }

    func stop() {
        self.timer?.invalidate()
        self.timer = nil
        if let observer = self.inactiveObserver {
            NotificationCenter.default.removeObserver(observer)
            self.inactiveObserver = nil
        }
    }

    private func update() {
        guard let alert = self.alert else {
            self.stop()
            return
        }
        guard let window = alert.viewIfLoaded?.window,
              UIApplication.shared.applicationState == .active,
              window.windowScene.map({ $0.activationState == .foregroundActive }) ?? true else {
            self.reset()
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        let deadline = self.deadline ?? now + Double(Self.duration)
        self.deadline = deadline
        self.setRemaining(max(0, Int(ceil(deadline - now))))
    }

    private func setRemaining(_ seconds: Int) {
        guard self.lastRemaining != seconds else {
            return
        }
        self.lastRemaining = seconds
        self.proceed?.isEnabled = seconds == 0
        self.alert?.message = seconds > 0 ? self.text.warningText + "\n\n" + self.text.wait(seconds) : self.text.warningText
    }
}

private final class MadSessionPickerDelegate: NSObject, UIDocumentPickerDelegate {
    private static var associationKey: UInt8 = 0
    private let completion: (URL?) -> Void
    private let cleanup: () -> Void

    private init(completion: @escaping (URL?) -> Void, cleanup: @escaping () -> Void) {
        self.completion = completion
        self.cleanup = cleanup
    }

    deinit {
        self.cleanup()
    }

    static func attach(to picker: UIDocumentPickerViewController, cleanup: @escaping () -> Void = {}, completion: @escaping (URL?) -> Void) {
        let delegate = MadSessionPickerDelegate(completion: completion, cleanup: cleanup)
        objc_setAssociatedObject(picker, &self.associationKey, delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        picker.delegate = delegate
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        self.completion(urls.first)
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        self.completion(nil)
    }
}
