import Foundation
import UIKit
import AccountContext
import ComponentFlow
import Display
import EmojiStatusComponent
import PresentationDataUtils
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import TooltipUI

public final class PeerBadgeComponent: Component {
    public typealias EnvironmentType = Empty

    public let context: AccountContext
    public let badge: PeerBadge
    public let size: CGSize
    public let isVisibleForAnimations: Bool
    public let action: (() -> Void)?

    public init(
        context: AccountContext,
        badge: PeerBadge,
        size: CGSize,
        isVisibleForAnimations: Bool = true,
        action: (() -> Void)? = nil
    ) {
        self.context = context
        self.badge = badge
        self.size = size
        self.isVisibleForAnimations = isVisibleForAnimations
        self.action = action
    }

    public static func ==(lhs: PeerBadgeComponent, rhs: PeerBadgeComponent) -> Bool {
        if lhs.context !== rhs.context {
            return false
        }
        if lhs.badge != rhs.badge {
            return false
        }
        if lhs.size != rhs.size {
            return false
        }
        if lhs.isVisibleForAnimations != rhs.isVisibleForAnimations {
            return false
        }
        if (lhs.action == nil) != (rhs.action == nil) {
            return false
        }
        return true
    }

    public final class View: UIControl {
        private let imageView: UIImageView
        private let placeholderView: UIView
        private var emojiView: ComponentView<Empty>?
        private var component: PeerBadgeComponent?
        private var requestedBadgeId: String?
        private var resolvedEmojiDocumentId: Int64?
        private var resolvedEmojiFile: TelegramMediaFile?
        private var emojiFileDisposable: Disposable?
        private var componentState: EmptyComponentState?

        override public init(frame: CGRect) {
            self.imageView = UIImageView()
            self.imageView.contentMode = .scaleAspectFit
            self.imageView.isUserInteractionEnabled = false

            self.placeholderView = UIView()
            self.placeholderView.isUserInteractionEnabled = false
            self.placeholderView.backgroundColor = UIColor(rgb: 0x8e99a8, alpha: 0.18)

            super.init(frame: frame)

            self.accessibilityTraits = [.button, .image]
            self.addSubview(self.placeholderView)
            self.addSubview(self.imageView)
            self.addTarget(self, action: #selector(self.pressed), for: .touchUpInside)
        }

        required public init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        deinit {
            self.emojiFileDisposable?.dispose()
        }

        @objc private func pressed() {
            guard let component = self.component else {
                return
            }
            if let action = component.action {
                action()
            } else {
                presentPeerBadgeInfo(context: component.context, badge: component.badge, sourceView: self)
            }
        }

        func update(component: PeerBadgeComponent, state: EmptyComponentState, transition: ComponentTransition) -> CGSize {
            self.component = component
            self.componentState = state
            self.accessibilityLabel = component.badge.title
            self.accessibilityHint = localizedPeerBadgeDetailsHint(
                languageCode: component.context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode
            )

            transition.setFrame(view: self.placeholderView, frame: CGRect(origin: .zero, size: component.size))
            self.placeholderView.layer.cornerRadius = component.size.width * 0.3

            switch component.badge.media {
            case .image:
                if let emojiView = self.emojiView {
                    self.emojiView = nil
                    emojiView.view?.removeFromSuperview()
                }
                transition.setFrame(view: self.imageView, frame: CGRect(origin: .zero, size: component.size))
                self.imageView.isHidden = false
                if self.requestedBadgeId != component.badge.id {
                    self.requestedBadgeId = component.badge.id
                    self.imageView.image = nil
                    self.placeholderView.isHidden = false
                    PeerBadgeRegistryStore.shared.loadImageData(
                        for: component.badge,
                        preferredSize: component.size.width > 22.0 ? 128 : 64,
                        completion: { [weak self] data in
                            guard
                                let self,
                                self.requestedBadgeId == component.badge.id,
                                let data,
                                let image = UIImage(data: data)
                            else {
                                return
                            }
                            self.imageView.image = image
                            self.placeholderView.isHidden = true
                            self.imageView.layer.animateAlpha(from: 0.0, to: 1.0, duration: 0.18)
                        }
                    )
                } else if self.imageView.image != nil {
                    self.placeholderView.isHidden = true
                }
            case let .customEmoji(documentId):
                self.requestedBadgeId = component.badge.id
                self.imageView.isHidden = true
                self.placeholderView.isHidden = self.resolvedEmojiFile != nil

                if self.resolvedEmojiDocumentId != documentId {
                    self.resolvedEmojiDocumentId = documentId
                    self.resolvedEmojiFile = nil
                    self.emojiFileDisposable?.dispose()
                    self.emojiFileDisposable = (component.context.engine.stickers.resolveInlineStickers(fileIds: [documentId])
                    |> deliverOnMainQueue).start(next: { [weak self] files in
                        guard let self, self.resolvedEmojiDocumentId == documentId else {
                            return
                        }
                        self.resolvedEmojiFile = files[documentId]
                        self.placeholderView.isHidden = self.resolvedEmojiFile != nil
                        self.componentState?.updated(transition: .immediate)
                    })
                }

                let emojiView: ComponentView<Empty>
                if let current = self.emojiView {
                    emojiView = current
                } else {
                    emojiView = ComponentView()
                    self.emojiView = emojiView
                }
                let animationContent: EmojiStatusComponent.AnimationContent
                if let resolvedEmojiFile = self.resolvedEmojiFile {
                    animationContent = .file(file: resolvedEmojiFile)
                } else {
                    animationContent = .customEmoji(fileId: documentId)
                }
                let emojiSize = emojiView.update(
                    transition: transition,
                    component: AnyComponent(EmojiStatusComponent(
                        context: component.context,
                        animationCache: component.context.animationCache,
                        animationRenderer: component.context.animationRenderer,
                        content: .animation(
                            content: animationContent,
                            size: CGSize(width: 80.0, height: 80.0),
                            placeholderColor: UIColor(rgb: 0x8e99a8, alpha: 0.2),
                            themeColor: nil,
                            loopMode: .forever
                        ),
                        size: component.size,
                        isVisibleForAnimations: component.isVisibleForAnimations,
                        useSharedAnimation: true,
                        action: { [weak self] in
                            self?.pressed()
                        }
                    )),
                    environment: {},
                    containerSize: component.size
                )
                if let emojiViewValue = emojiView.view {
                    if emojiViewValue.superview == nil {
                        self.addSubview(emojiViewValue)
                    }
                    transition.setFrame(
                        view: emojiViewValue,
                        frame: CGRect(
                            origin: CGPoint(
                                x: floor((component.size.width - emojiSize.width) * 0.5),
                                y: floor((component.size.height - emojiSize.height) * 0.5)
                            ),
                            size: emojiSize
                        )
                    )
                }
            }
            return component.size
        }
    }

    public func makeView() -> View {
        return View(frame: CGRect())
    }

    public func update(
        view: View,
        availableSize: CGSize,
        state: EmptyComponentState,
        environment: Environment<Empty>,
        transition: ComponentTransition
    ) -> CGSize {
        return view.update(component: self, state: state, transition: transition)
    }
}

private func localizedPeerBadgeDetailsHint(languageCode: String) -> String {
    if languageCode.hasPrefix("ru") {
        return "Показать описание бейджа"
    } else if languageCode.hasPrefix("uk") {
        return "Показати опис бейджа"
    } else {
        return "Show badge details"
    }
}

private let peerBadgeTitleLimit = 40
private let peerBadgeDescriptionLimit = 140
private let peerBadgeMaxMarksPerCharacter = 2

func peerBadgeTooltipText(_ value: String, limit: Int, singleLine: Bool) -> String {
    var scalars = String.UnicodeScalarView()
    var marks = 0
    for scalar in value.unicodeScalars {
        let properties = scalar.properties
        switch properties.generalCategory {
        case .nonspacingMark, .enclosingMark, .spacingMark:
            marks += 1
            if marks > peerBadgeMaxMarksPerCharacter {
                continue
            }
        case .control, .format, .lineSeparator, .paragraphSeparator:
            marks = 0
            if scalar == "\u{200D}" || (0xE0020 ... 0xE007F).contains(scalar.value) {
                scalars.append(scalar)
            } else if scalar == "\n" && !singleLine {
                scalars.append(scalar)
            } else {
                scalars.append(" ")
            }
            continue
        default:
            marks = 0
        }
        scalars.append(scalar)
    }
    var lines = String(scalars).components(separatedBy: "\n").map { line in
        line.split(whereSeparator: { $0 == " " }).joined(separator: " ")
    }.filter { !$0.isEmpty }
    if lines.count > 3 {
        lines = Array(lines.prefix(3))
    }
    let text = lines.joined(separator: singleLine ? " " : "\n")
    if text.count <= limit {
        return text
    }
    return String(text.prefix(limit - 1)).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
}

public func presentPeerBadgeInfo(context: AccountContext, badge: PeerBadge, sourceView: UIView) {
    guard let window = sourceView.window else {
        return
    }
    let title = peerBadgeTooltipText(badge.title, limit: peerBadgeTitleLimit, singleLine: true)
    let description = peerBadgeTooltipText(badge.description, limit: peerBadgeDescriptionLimit, singleLine: false)
    if title.isEmpty && description.isEmpty {
        return
    }
    let text = NSMutableAttributedString()
    if !title.isEmpty {
        text.append(NSAttributedString(string: title, font: Font.semibold(14.0), textColor: .white))
    }
    if !description.isEmpty {
        if text.length != 0 {
            text.append(NSAttributedString(string: "\n", font: Font.regular(4.0), textColor: .white))
        }
        text.append(NSAttributedString(string: description, font: Font.regular(13.0), textColor: UIColor(white: 1.0, alpha: 0.75)))
    }
    let sourceRect = sourceView.convert(sourceView.bounds, to: window)
    let showBelow = sourceRect.minY < window.safeAreaInsets.top + 120.0
    let controller = TooltipScreen(
        account: context.account,
        sharedContext: context.sharedContext,
        text: .attributedString(text: text),
        constrainWidth: 260.0,
        location: .point(sourceRect, showBelow ? .top : .bottom),
        displayDuration: .custom(4.0),
        shouldDismissOnTouch: { _, _ in
            return .dismiss(consume: false)
        }
    )
    context.sharedContext.mainWindow?.present(controller, on: .root)
}
