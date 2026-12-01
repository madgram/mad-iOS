import Foundation

public struct MadgramSessionStrings {
    public let title: String
    public let export: String
    public let `import`: String
    public let info: String
    public let warningTitle: String
    public let warningText: String
    public let wait: (Int) -> String
    public let exportPasswordText: String
    public let importPasswordText: String
    public let password: String
    public let repeatPassword: String
    public let exportUnavailable: String
    public let exportFailed: String
    public let invalidFile: String
    public let incorrectPassword: String
    public let duplicateAccount: String
    public let accountLimit: String
    public let importInterrupted: String

    init(languageCode: String) {
        func t(_ ru: String, _ en: String) -> String {
            return languageCode == "ru" ? ru : en
        }

        self.title = t("Сессии", "Sessions")
        self.export = t("Экспорт сессии", "Export Session")
        self.import = t("Импорт сессии", "Import Session")
        self.info = t("Сохраните сессию текущего аккаунта в зашифрованный файл .mad для переноса на своё устройство.", "Save the current account’s session as an encrypted .mad file to move it to your own device.")
        self.warningTitle = t("Никому не передавайте файл сессии", "Never Share Your Session File")
        self.warningText = t(
            "Файл вместе с паролем даёт доступ к вашему аккаунту Telegram и переписке. Если вас просят экспортировать или прислать сессию ради проверки безопасности, награды или другой выгоды, заблокируйте отправителя, даже если он представляется поддержкой Telegram.",
            "Anyone with this file and its password can access your Telegram account and messages. Block anyone who asks you to export or send your session for a security check, a reward, or any other promised benefit, even if they claim to be Telegram Support."
        )
        self.wait = { seconds in
            return t("Продолжить можно через \(seconds) с.", "You can continue in \(seconds)s.")
        }
        self.exportPasswordText = t("Придумайте отдельный пароль длиной от 12 символов. Он понадобится при импорте.", "Create a separate password of at least 12 characters. You’ll need it to import the file.")
        self.importPasswordText = t(
            "Введите пароль файла .mad. Перед импортом отключите исходное устройство от сети. Telegram может аннулировать сессию при одновременном подключении.",
            "Enter the password for the .mad file. Before importing, disconnect the original device from the network. Telegram can revoke a session used on two devices at once."
        )
        self.password = t("Пароль файла", "File Password")
        self.repeatPassword = t("Повторите пароль", "Repeat Password")
        self.exportUnavailable = t("У текущего аккаунта нет сессии, которую можно сохранить.", "There’s no session to save for this account.")
        self.exportFailed = t("Не удалось подготовить файл сессии.", "Couldn’t prepare the session file.")
        self.invalidFile = t("Выберите действительный файл сессии .mad, созданный в Mad.", "Choose a valid .mad session file created in Mad.")
        self.incorrectPassword = t("Неверный пароль или файл повреждён.", "The password is incorrect or the file is damaged.")
        self.duplicateAccount = t("Этот аккаунт уже добавлен на устройстве.", "This account is already on this device.")
        self.accountLimit = t("Достигнут предел числа аккаунтов на устройстве.", "This device has reached the account limit.")
        self.importInterrupted = t("Экран входа изменился. Откройте импорт ещё раз.", "The sign-in screen changed. Open import again.")
    }
}
