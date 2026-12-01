import Foundation
import UIKit
import TelegramPresentationData

final class MadClientIdSheet: UIViewController, UITextFieldDelegate {
    private struct Field {
        let title: String
        let value: String
    }

    private let theme: PresentationTheme
    private let strings: MadAccountsStrings
    private let platformName: String
    private let dashboardUrl = URL(string: "https://developer.spotify.com/dashboard/create")!
    private let fields: [Field]
    private let initialValue: String?
    private let isValid: (String) -> Bool
    private let submit: (String) -> Void

    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let textField = UITextField()
    private let errorLabel = UILabel()

    init(theme: PresentationTheme, strings: MadAccountsStrings, platformName: String, redirect: String, initialValue: String?, isValid: @escaping (String) -> Bool, submit: @escaping (String) -> Void) {
        self.theme = theme
        self.strings = strings
        self.platformName = platformName
        self.fields = [
            Field(title: strings.clientIdFieldName, value: "mad"),
            Field(title: strings.clientIdFieldDescription, value: "mad now listening"),
            Field(title: strings.clientIdFieldRedirect, value: redirect)
        ]
        self.initialValue = initialValue
        self.isValid = isValid
        self.submit = submit
        super.init(nibName: nil, bundle: nil)
        self.modalPresentationStyle = .pageSheet
        self.overrideUserInterfaceStyle = theme.overallDarkAppearance ? .dark : .light
        if #available(iOS 15.0, *) {
            self.sheetPresentationController?.prefersGrabberVisible = true
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let list = self.theme.list
        self.view.backgroundColor = list.blocksBackgroundColor

        let closeButton = UIButton(type: .system)
        closeButton.setImage(UIImage(systemName: "xmark.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 26, weight: .regular)), for: .normal)
        closeButton.tintColor = list.itemSecondaryTextColor.withAlphaComponent(0.6)
        closeButton.addTarget(self, action: #selector(self.closePressed), for: .touchUpInside)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(closeButton)

        self.scrollView.alwaysBounceVertical = true
        self.scrollView.keyboardDismissMode = .interactive
        self.scrollView.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(self.scrollView)

        self.stack.axis = .vertical
        self.stack.spacing = 22
        self.stack.translatesAutoresizingMaskIntoConstraints = false
        self.scrollView.addSubview(self.stack)

        let bottomAnchor: NSLayoutYAxisAnchor
        if #available(iOS 15.0, *) {
            bottomAnchor = self.view.keyboardLayoutGuide.topAnchor
        } else {
            bottomAnchor = self.view.safeAreaLayoutGuide.bottomAnchor
        }

        NSLayoutConstraint.activate([
            closeButton.topAnchor.constraint(equalTo: self.view.topAnchor, constant: 14),
            closeButton.trailingAnchor.constraint(equalTo: self.view.trailingAnchor, constant: -14),
            self.scrollView.topAnchor.constraint(equalTo: self.view.topAnchor),
            self.scrollView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            self.scrollView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
            self.scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            self.stack.topAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.topAnchor, constant: 34),
            self.stack.bottomAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
            self.stack.leadingAnchor.constraint(equalTo: self.scrollView.frameLayoutGuide.leadingAnchor, constant: 20),
            self.stack.trailingAnchor.constraint(equalTo: self.scrollView.frameLayoutGuide.trailingAnchor, constant: -20)
        ])
        self.view.bringSubviewToFront(closeButton)

        let header = UIStackView()
        header.axis = .vertical
        header.spacing = 8
        header.addArrangedSubview(self.label(self.strings.clientIdTitle(self.platformName), font: .systemFont(ofSize: 28, weight: .bold), color: list.itemPrimaryTextColor))
        header.addArrangedSubview(self.label(self.strings.clientIdIntro, font: .systemFont(ofSize: 15), color: list.itemSecondaryTextColor))
        self.stack.addArrangedSubview(header)

        let openButton = UIButton(type: .system)
        openButton.setTitle(self.strings.clientIdOpenDashboard, for: .normal)
        openButton.setImage(UIImage(systemName: "arrow.up.right.square"), for: .normal)
        openButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        openButton.tintColor = list.itemAccentColor
        openButton.contentHorizontalAlignment = .leading
        openButton.semanticContentAttribute = .forceRightToLeft
        openButton.addTarget(self, action: #selector(self.openPressed), for: .touchUpInside)
        self.stack.addArrangedSubview(self.step(1, self.strings.clientIdStepCreate, extra: [openButton]))

        let fieldsCard = self.card()
        let fieldsStack = UIStackView()
        fieldsStack.axis = .vertical
        fieldsStack.translatesAutoresizingMaskIntoConstraints = false
        for (index, field) in self.fields.enumerated() {
            if index != 0 {
                let separator = UIView()
                separator.backgroundColor = list.itemBlocksSeparatorColor
                separator.heightAnchor.constraint(equalToConstant: 1.0 / UIScreen.main.scale).isActive = true
                fieldsStack.addArrangedSubview(separator)
            }
            fieldsStack.addArrangedSubview(self.copyRow(field))
        }
        self.pin(fieldsStack, in: fieldsCard, inset: .zero)
        self.stack.addArrangedSubview(self.step(2, self.strings.clientIdStepFields, extra: [fieldsCard]))

        self.stack.addArrangedSubview(self.step(3, self.strings.clientIdStepApi, extra: []))
        self.stack.addArrangedSubview(self.step(4, self.strings.clientIdStepUsers, extra: []))

        let inputCard = self.card()
        self.textField.placeholder = "Client ID"
        self.textField.text = self.initialValue
        self.textField.font = .monospacedSystemFont(ofSize: 15, weight: .regular)
        self.textField.textColor = list.itemPrimaryTextColor
        self.textField.autocapitalizationType = .none
        self.textField.autocorrectionType = .no
        self.textField.spellCheckingType = .no
        self.textField.returnKeyType = .done
        self.textField.clearButtonMode = .whileEditing
        self.textField.delegate = self
        self.textField.addTarget(self, action: #selector(self.textChanged), for: .editingChanged)
        let pasteButton = UIButton(type: .system)
        pasteButton.setTitle(self.strings.clientIdPaste, for: .normal)
        pasteButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        pasteButton.tintColor = list.itemAccentColor
        pasteButton.setContentHuggingPriority(.required, for: .horizontal)
        pasteButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        pasteButton.addTarget(self, action: #selector(self.pastePressed), for: .touchUpInside)
        let inputRow = UIStackView(arrangedSubviews: [self.textField, pasteButton])
        inputRow.spacing = 12
        inputRow.alignment = .center
        inputRow.heightAnchor.constraint(greaterThanOrEqualToConstant: 50).isActive = true
        self.pin(inputRow, in: inputCard, inset: UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16))
        self.errorLabel.font = .systemFont(ofSize: 13)
        self.errorLabel.textColor = list.itemDestructiveColor
        self.errorLabel.numberOfLines = 0
        self.errorLabel.text = self.strings.clientIdInvalid
        self.errorLabel.isHidden = true
        self.stack.addArrangedSubview(self.step(5, self.strings.clientIdStepPaste, extra: [inputCard, self.errorLabel]))

        let connectButton = UIButton(type: .system)
        connectButton.setTitle(self.strings.clientIdContinue, for: .normal)
        connectButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        connectButton.setTitleColor(list.itemCheckColors.foregroundColor, for: .normal)
        connectButton.backgroundColor = list.itemAccentColor
        connectButton.layer.cornerRadius = 12
        connectButton.layer.cornerCurve = .continuous
        connectButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        connectButton.addTarget(self, action: #selector(self.connectPressed), for: .touchUpInside)

        let copyAllButton = UIButton(type: .system)
        copyAllButton.setTitle(self.strings.clientIdCopyAll, for: .normal)
        copyAllButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        copyAllButton.tintColor = list.itemAccentColor
        copyAllButton.addTarget(self, action: #selector(self.copyAllPressed(_:)), for: .touchUpInside)

        let actions = UIStackView(arrangedSubviews: [connectButton, copyAllButton])
        actions.axis = .vertical
        actions.spacing = 8
        self.stack.setCustomSpacing(30, after: self.stack.arrangedSubviews.last!)
        self.stack.addArrangedSubview(actions)
    }

    private func label(_ text: String, font: UIFont, color: UIColor) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = font
        label.textColor = color
        label.numberOfLines = 0
        return label
    }

    private func card() -> UIView {
        let view = UIView()
        view.backgroundColor = self.theme.list.itemBlocksBackgroundColor
        view.layer.cornerRadius = 12
        view.layer.cornerCurve = .continuous
        view.clipsToBounds = true
        return view
    }

    private func pin(_ content: UIView, in container: UIView, inset: UIEdgeInsets) {
        content.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: container.topAnchor, constant: inset.top),
            content.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -inset.bottom),
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: inset.left),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -inset.right)
        ])
    }

    private func step(_ number: Int, _ text: String, extra: [UIView]) -> UIView {
        let list = self.theme.list
        let badge = UILabel()
        badge.text = "\(number)"
        badge.font = .systemFont(ofSize: 14, weight: .bold)
        badge.textColor = list.itemCheckColors.foregroundColor
        badge.textAlignment = .center
        badge.backgroundColor = list.itemAccentColor
        badge.layer.cornerRadius = 13
        badge.clipsToBounds = true
        badge.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 26),
            badge.heightAnchor.constraint(equalToConstant: 26)
        ])
        let badgeColumn = UIView()
        badgeColumn.addSubview(badge)
        NSLayoutConstraint.activate([
            badge.topAnchor.constraint(equalTo: badgeColumn.topAnchor),
            badge.leadingAnchor.constraint(equalTo: badgeColumn.leadingAnchor),
            badge.trailingAnchor.constraint(equalTo: badgeColumn.trailingAnchor)
        ])

        let content = UIStackView()
        content.axis = .vertical
        content.spacing = 10
        let title = self.label(text, font: .systemFont(ofSize: 16, weight: .medium), color: list.itemPrimaryTextColor)
        let titleWrap = UIView()
        self.pin(title, in: titleWrap, inset: UIEdgeInsets(top: 3, left: 0, bottom: 0, right: 0))
        content.addArrangedSubview(titleWrap)
        for view in extra {
            content.addArrangedSubview(view)
        }

        let row = UIStackView(arrangedSubviews: [badgeColumn, content])
        row.spacing = 12
        row.alignment = .fill
        return row
    }

    private func copyRow(_ field: Field) -> UIView {
        let list = self.theme.list
        let button = MadClientIdCopyRow()
        button.value = field.value
        let caption = self.label(field.title, font: .systemFont(ofSize: 12, weight: .medium), color: list.itemSecondaryTextColor)
        let value = self.label(field.value, font: .monospacedSystemFont(ofSize: 14, weight: .regular), color: list.itemPrimaryTextColor)
        value.lineBreakMode = .byCharWrapping
        let texts = UIStackView(arrangedSubviews: [caption, value])
        texts.axis = .vertical
        texts.spacing = 3
        texts.isUserInteractionEnabled = false
        let icon = UIImageView(image: UIImage(systemName: "doc.on.doc"))
        icon.tintColor = list.itemAccentColor
        icon.contentMode = .center
        icon.setContentHuggingPriority(.required, for: .horizontal)
        icon.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.icon = icon
        let row = UIStackView(arrangedSubviews: [texts, icon])
        row.spacing = 12
        row.alignment = .center
        row.isUserInteractionEnabled = false
        self.pin(row, in: button, inset: UIEdgeInsets(top: 11, left: 16, bottom: 11, right: 16))
        button.addTarget(self, action: #selector(self.copyRowPressed(_:)), for: .touchUpInside)
        button.accessibilityLabel = "\(field.title), \(field.value)"
        button.accessibilityHint = self.strings.clientIdCopy
        return button
    }

    private func instructionsText() -> String {
        var lines: [String] = [self.strings.clientIdTitle(self.platformName), self.strings.clientIdIntro, ""]
        lines.append("1. \(self.strings.clientIdStepCreate)")
        lines.append("   \(self.dashboardUrl.absoluteString)")
        lines.append("2. \(self.strings.clientIdStepFields)")
        for field in self.fields {
            lines.append("   \(field.title): \(field.value)")
        }
        lines.append("3. \(self.strings.clientIdStepApi)")
        lines.append("4. \(self.strings.clientIdStepUsers)")
        lines.append("5. \(self.strings.clientIdStepPaste)")
        return lines.joined(separator: "\n")
    }

    @objc private func closePressed() {
        self.dismiss(animated: true)
    }

    @objc private func openPressed() {
        UIApplication.shared.open(self.dashboardUrl)
    }

    @objc private func copyRowPressed(_ sender: MadClientIdCopyRow) {
        UIPasteboard.general.string = sender.value
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        sender.icon?.image = UIImage(systemName: "checkmark")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak sender] in
            sender?.icon?.image = UIImage(systemName: "doc.on.doc")
        }
    }

    @objc private func copyAllPressed(_ sender: UIButton) {
        UIPasteboard.general.string = self.instructionsText()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        sender.setTitle(self.strings.clientIdCopied, for: .normal)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self, weak sender] in
            guard let self else {
                return
            }
            sender?.setTitle(self.strings.clientIdCopyAll, for: .normal)
        }
    }

    @objc private func pastePressed() {
        guard let value = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return
        }
        self.textField.text = value
        self.errorLabel.isHidden = true
    }

    @objc private func textChanged() {
        self.errorLabel.isHidden = true
    }

    @objc private func connectPressed() {
        let value = (self.textField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard self.isValid(value) else {
            self.errorLabel.isHidden = false
            UINotificationFeedbackGenerator().notificationOccurred(.error)
            let animation = CAKeyframeAnimation(keyPath: "transform.translation.x")
            animation.values = [0, -8, 8, -5, 5, 0]
            animation.duration = 0.35
            self.textField.superview?.superview?.layer.add(animation, forKey: "shake")
            return
        }
        self.view.endEditing(true)
        let submit = self.submit
        self.dismiss(animated: true, completion: {
            submit(value)
        })
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        self.connectPressed()
        return false
    }
}

private final class MadClientIdCopyRow: UIControl {
    var value = ""
    weak var icon: UIImageView?

    override var isHighlighted: Bool {
        didSet {
            self.alpha = self.isHighlighted ? 0.55 : 1.0
        }
    }
}
