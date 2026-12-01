import Foundation
import UIKit
import Display
import ComponentFlow
import TelegramPresentationData
import MadProfileLinks
import MadProfileLinksCore

struct ProfileMadRowColors: Equatable {
    var primary: UIColor
    var secondary: UIColor
    var accent: UIColor
    var disabled: UIColor
    var verified: UIColor
    var separator: UIColor
    var fontSize: CGFloat
    var disclosureArrow: UIImage?
}

private final class ProfileMadAccountChipView: UIControl {
    let iconView = UIImageView()
    let label = UILabel()
    let verifiedView = UIImageView()
    private var iconAccountId: String?

    override init(frame: CGRect) {
        super.init(frame: frame)
        self.iconView.contentMode = .scaleAspectFit
        self.iconView.isUserInteractionEnabled = false
        self.label.isUserInteractionEnabled = false
        self.verifiedView.isUserInteractionEnabled = false
        self.label.font = UIFont.systemFont(ofSize: 15.0, weight: .medium)
        self.addSubview(self.iconView)
        self.addSubview(self.label)
        self.addSubview(self.verifiedView)
        self.isAccessibilityElement = true
        self.accessibilityTraits = .link
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet {
            self.alpha = self.isHighlighted ? 0.55 : 1.0
        }
    }

    func update(account: MadLinksAccount, color: UIColor, verifiedColor: UIColor, height: CGFloat) -> CGFloat {
        if self.iconAccountId != account.id {
            self.iconAccountId = account.id
            self.iconView.image = nil
            MadLinksUI.setIcon(for: account, apply: { [weak self] image in
                if self?.iconAccountId == account.id {
                    self?.iconView.image = image
                }
            })
        }
        self.label.text = account.title
        self.label.textColor = color
        self.accessibilityLabel = MadLinksPlatformInfo.name(account.platform) + ", " + account.title
        let labelSize = self.label.sizeThatFits(CGSize(width: 180.0, height: 22.0))
        let labelWidth = min(180.0, ceil(labelSize.width))
        let top = floor((height - 26.0) / 2.0)
        self.iconView.frame = CGRect(x: 0.0, y: top, width: 26.0, height: 26.0)
        self.label.frame = CGRect(x: 34.0, y: top, width: labelWidth, height: 26.0)
        var width = 34.0 + labelWidth
        if account.verified, let image = MadLinksUI.verifiedImage(color: verifiedColor, size: 12.0) {
            self.verifiedView.isHidden = false
            self.verifiedView.image = image
            self.verifiedView.frame = CGRect(x: width + 4.0, y: floor((height - image.size.height) / 2.0), width: image.size.width, height: image.size.height)
            width += 4.0 + image.size.width
        } else {
            self.verifiedView.isHidden = true
        }
        return width
    }
}

private final class ProfileMadScrollDelegate: NSObject, UIScrollViewDelegate {
    var onScroll: (() -> Void)?

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        self.onScroll?()
    }
}

final class ProfileMadAccountsRowContent: ProfileInfoRowCustomContent {
    var accounts: [MadLinksAccount] = []
    var colors: ProfileMadRowColors?
    var onAccount: ((MadLinksAccount) -> Void)?

    private let scrollView = UIScrollView()
    private var chips: [ProfileMadAccountChipView] = []
    private var separators: [UIView] = []
    private let leftButton = UIButton(type: .custom)
    private let rightButton = UIButton(type: .custom)
    private let scrollDelegate = ProfileMadScrollDelegate()

    override init() {
        super.init()
        self.scrollView.showsHorizontalScrollIndicator = false
        self.scrollView.showsVerticalScrollIndicator = false
        self.scrollView.alwaysBounceHorizontal = true
        self.scrollView.scrollsToTop = false
        self.scrollDelegate.onScroll = { [weak self] in
            self?.updateArrows()
        }
        self.scrollView.delegate = self.scrollDelegate
        self.view.addSubview(self.scrollView)
        self.view.addSubview(self.leftButton)
        self.view.addSubview(self.rightButton)
        self.leftButton.addAction(UIAction(handler: { [weak self] _ in
            self?.scrollByPage(-1.0)
        }), for: .touchUpInside)
        self.rightButton.addAction(UIAction(handler: { [weak self] _ in
            self?.scrollByPage(1.0)
        }), for: .touchUpInside)
    }

    override var takesTouches: Bool {
        return true
    }

    private func scrollByPage(_ direction: CGFloat) {
        let maxOffset = max(0.0, self.scrollView.contentSize.width - self.scrollView.bounds.width)
        let target = min(maxOffset, max(0.0, self.scrollView.contentOffset.x + direction * self.scrollView.bounds.width * 0.8))
        self.scrollView.setContentOffset(CGPoint(x: target, y: 0.0), animated: true)
    }

    private func chipPressed(_ sender: ProfileMadAccountChipView) {
        guard let index = self.chips.firstIndex(of: sender), index < self.accounts.count else {
            return
        }
        self.onAccount?(self.accounts[index])
    }

    private func updateArrows() {
        guard let colors = self.colors else {
            return
        }
        let maxOffset = max(0.0, self.scrollView.contentSize.width - self.scrollView.bounds.width)
        let scrollable = maxOffset > 1.0
        self.leftButton.isHidden = !scrollable
        self.rightButton.isHidden = !scrollable
        let canLeft = self.scrollView.contentOffset.x > 1.0
        let canRight = self.scrollView.contentOffset.x < maxOffset - 1.0
        self.leftButton.setImage(MadLinksUI.rasterizedSymbol("chevron.left", pointSize: 14.0, weight: .semibold, color: canLeft ? colors.accent : colors.disabled), for: .normal)
        self.rightButton.setImage(MadLinksUI.rasterizedSymbol("chevron.right", pointSize: 14.0, weight: .semibold, color: canRight ? colors.accent : colors.disabled), for: .normal)
        self.leftButton.isUserInteractionEnabled = canLeft
        self.rightButton.isUserInteractionEnabled = canRight
    }

    override var accessibilityValue: String? {
        return self.accounts.map { MadLinksPlatformInfo.name($0.platform) + ", " + $0.title }.joined(separator: "; ")
    }

    override func measure(width: CGFloat, transition: ComponentTransition) -> CGFloat {
        guard let colors = self.colors else {
            return 0.0
        }
        let height: CGFloat = 58.0
        while self.chips.count < self.accounts.count {
            let chip = ProfileMadAccountChipView(frame: .zero)
            chip.addAction(UIAction(handler: { [weak self, weak chip] _ in
                if let chip {
                    self?.chipPressed(chip)
                }
            }), for: .touchUpInside)
            self.scrollView.addSubview(chip)
            self.chips.append(chip)
        }
        while self.chips.count > self.accounts.count {
            self.chips.removeLast().removeFromSuperview()
        }
        let separatorCount = max(0, self.accounts.count - 1)
        while self.separators.count < separatorCount {
            let separator = UIView()
            self.scrollView.addSubview(separator)
            self.separators.append(separator)
        }
        while self.separators.count > separatorCount {
            self.separators.removeLast().removeFromSuperview()
        }

        let arrowWidth: CGFloat = 32.0
        var x: CGFloat = 4.0
        for (index, account) in self.accounts.enumerated() {
            let chip = self.chips[index]
            let chipWidth = chip.update(account: account, color: colors.primary, verifiedColor: colors.verified, height: height)
            chip.frame = CGRect(x: x, y: 0.0, width: chipWidth, height: height)
            x += chipWidth
            if index < separatorCount {
                let separator = self.separators[index]
                separator.backgroundColor = colors.separator
                separator.frame = CGRect(x: x + 12.0, y: floor((height - 20.0) / 2.0), width: UIScreenPixel * 2.0, height: 20.0)
                x += 24.0
            }
        }
        x += 4.0
        let scrollFrame = CGRect(x: arrowWidth, y: 0.0, width: max(1.0, width - arrowWidth * 2.0), height: height)
        if x < scrollFrame.width {
            self.scrollView.frame = CGRect(x: 12.0, y: 0.0, width: max(1.0, width - 24.0), height: height)
        } else {
            self.scrollView.frame = scrollFrame
        }
        self.scrollView.contentSize = CGSize(width: x, height: height)
        if self.scrollView.contentOffset.x > max(0.0, x - self.scrollView.bounds.width) {
            self.scrollView.contentOffset = CGPoint(x: max(0.0, x - self.scrollView.bounds.width), y: 0.0)
        }
        self.leftButton.frame = CGRect(x: 0.0, y: 0.0, width: arrowWidth, height: height)
        self.rightButton.frame = CGRect(x: width - arrowWidth, y: 0.0, width: arrowWidth, height: height)
        self.updateArrows()
        return height
    }
}

final class ProfileMadAccountRowContent: ProfileInfoRowCustomContent {
    enum Content: Equatable {
        case account(MadLinksAccount)
        case more(String)
    }

    var content: Content?
    var colors: ProfileMadRowColors?

    private let iconView = UIImageView()
    private var iconAccountId: String?
    private let titleLabel = UILabel()
    private let verifiedView = UIImageView()
    private let subtitleLabel = UILabel()
    private let arrowView = UIImageView()

    static let iconSize: CGFloat = 30.0

    override init() {
        super.init()
        self.iconView.contentMode = .scaleAspectFit
        for view in [self.iconView, self.titleLabel, self.verifiedView, self.subtitleLabel, self.arrowView] as [UIView] {
            view.isUserInteractionEnabled = false
            self.view.addSubview(view)
        }
    }

    override var accessibilityValue: String? {
        if case let .account(account) = self.content {
            return account.title
        }
        return nil
    }

    override func measure(width: CGFloat, transition: ComponentTransition) -> CGFloat {
        guard let content = self.content, let colors = self.colors else {
            return 0.0
        }
        let sideInset = ProfileInfoCardView.horizontalInset
        let iconSize = ProfileMadAccountRowContent.iconSize
        let height: CGFloat
        let textLeft: CGFloat
        switch content {
        case let .account(account):
            height = 58.0
            textLeft = sideInset + iconSize + 12.0
            self.iconView.isHidden = false
            if self.iconAccountId != account.id {
                self.iconAccountId = account.id
                self.iconView.image = nil
                MadLinksUI.setIcon(for: account, apply: { [weak self] image in
                    if self?.iconAccountId == account.id {
                        self?.iconView.image = image
                    }
                })
            }
            self.titleLabel.attributedText = NSAttributedString(string: MadLinksPlatformInfo.name(account.platform), font: Font.medium(colors.fontSize), textColor: colors.primary)
            self.subtitleLabel.attributedText = NSAttributedString(string: account.title, font: Font.regular(13.0), textColor: colors.secondary)
            self.subtitleLabel.isHidden = false
            self.verifiedView.isHidden = !account.verified
            self.verifiedView.image = account.verified ? MadLinksUI.verifiedImage(color: colors.verified, size: 14.0) : nil
            self.arrowView.image = account.url == nil ? nil : MadLinksUI.externalArrowImage(color: colors.secondary)
        case let .more(text):
            height = 44.0
            textLeft = sideInset
            self.iconView.isHidden = true
            self.iconAccountId = nil
            self.verifiedView.isHidden = true
            self.subtitleLabel.isHidden = true
            self.titleLabel.attributedText = NSAttributedString(string: text, font: Font.regular(colors.fontSize), textColor: colors.accent)
            self.arrowView.image = colors.disclosureArrow
        }

        let arrowSize = self.arrowView.image?.size ?? CGSize()
        let rightInset: CGFloat = 16.0 + arrowSize.width + 12.0
        let verifiedWidth: CGFloat = self.verifiedView.isHidden ? 0.0 : 24.0
        let textWidth = max(1.0, width - textLeft - rightInset)
        let titleSize = self.titleLabel.sizeThatFits(CGSize(width: max(1.0, textWidth - verifiedWidth), height: 100.0))
        let titleWidth = min(ceil(titleSize.width), max(1.0, textWidth - verifiedWidth))
        let subtitleSize = self.subtitleLabel.isHidden ? CGSize() : self.subtitleLabel.sizeThatFits(CGSize(width: textWidth, height: 100.0))

        self.iconView.frame = CGRect(x: sideInset, y: floorToScreenPixels((height - iconSize) / 2.0), width: iconSize, height: iconSize)
        let textHeight = self.subtitleLabel.isHidden ? ceil(titleSize.height) : ceil(titleSize.height) + ceil(subtitleSize.height) + 1.0
        let textTop = floorToScreenPixels((height - textHeight) / 2.0)
        let titleFrame = CGRect(x: textLeft, y: textTop, width: titleWidth, height: ceil(titleSize.height))
        self.titleLabel.frame = titleFrame
        if let verifiedImage = self.verifiedView.image, !self.verifiedView.isHidden {
            self.verifiedView.frame = CGRect(origin: CGPoint(x: titleFrame.maxX + 5.0, y: floorToScreenPixels(titleFrame.midY - verifiedImage.size.height / 2.0)), size: verifiedImage.size)
        }
        self.subtitleLabel.frame = CGRect(x: textLeft, y: textTop + ceil(titleSize.height) + 1.0, width: min(textWidth, ceil(subtitleSize.width)), height: ceil(subtitleSize.height))
        if self.arrowView.image != nil {
            let arrowX: CGFloat
            if case .more = content {
                arrowX = width - 7.0 - arrowSize.width - 8.0
            } else {
                arrowX = width - 18.0 - arrowSize.width
            }
            self.arrowView.isHidden = false
            self.arrowView.frame = CGRect(origin: CGPoint(x: arrowX, y: floorToScreenPixels((height - arrowSize.height) / 2.0)), size: arrowSize)
        } else {
            self.arrowView.isHidden = true
        }
        return height
    }
}

final class ProfileMadActivityRowContent: ProfileInfoRowCustomContent {
    enum Content: Equatable {
        case music(MadLinksActivity.Music)
        case game(MadLinksActivity.Game)

        var platform: String {
            switch self {
            case let .music(music):
                return music.platform
            case let .game(game):
                return game.platform
            }
        }

        var url: String? {
            switch self {
            case let .music(music):
                return music.url
            case let .game(game):
                return game.url
            }
        }

        var artwork: String? {
            switch self {
            case let .music(music):
                return music.artwork
            case let .game(game):
                return game.artwork
            }
        }
    }

    var content: Content?
    var colors: ProfileMadRowColors?
    var strings: PresentationStrings?

    private let artworkView = UIImageView()
    private var artworkKey: String?
    private let eyebrowLabel = UILabel()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let platformView = UIImageView()
    private var platformKey: String?
    private let arrowView = UIImageView()
    private let elapsedLabel = UILabel()
    private let durationLabel = UILabel()
    private let trackView = UIView()
    private let fillView = UIView()

    private var timeline: MadLinksActivity.Timeline?
    private var timelineTimer: Foundation.Timer?
    private var timelineLayout: (barFrame: CGRect, elapsedX: CGFloat, centerY: CGFloat, color: UIColor)?

    override init() {
        super.init()
        self.artworkView.contentMode = .scaleAspectFill
        self.artworkView.clipsToBounds = true
        self.trackView.layer.cornerRadius = 1.5
        self.fillView.layer.cornerRadius = 1.5
        for view in [self.artworkView, self.eyebrowLabel, self.titleLabel, self.subtitleLabel, self.platformView, self.arrowView, self.trackView, self.fillView, self.elapsedLabel, self.durationLabel] as [UIView] {
            view.isUserInteractionEnabled = false
            self.view.addSubview(view)
        }
    }

    deinit {
        self.timelineTimer?.invalidate()
    }

    override var accessibilityValue: String? {
        return [self.titleLabel.text, self.subtitleLabel.text].compactMap { $0 }.joined(separator: ", ")
    }

    private func updateTimelineProgress() {
        guard let timeline = self.timeline, let layout = self.timelineLayout else {
            return
        }
        let position = timeline.position(at: Date().timeIntervalSince1970)
        let fraction = timeline.duration > 0.0 ? CGFloat(position / timeline.duration) : 0.0
        self.fillView.frame = CGRect(origin: layout.barFrame.origin, size: CGSize(width: max(layout.barFrame.height, floorToScreenPixels(layout.barFrame.width * fraction)), height: layout.barFrame.height))
        self.elapsedLabel.attributedText = NSAttributedString(string: MadLinksActivity.Timeline.format(position), font: Font.with(size: 11.0, traits: .monospacedNumbers), textColor: layout.color)
        let elapsedSize = self.elapsedLabel.sizeThatFits(CGSize(width: 80.0, height: 20.0))
        self.elapsedLabel.frame = CGRect(origin: CGPoint(x: layout.elapsedX, y: floorToScreenPixels(layout.centerY - ceil(elapsedSize.height) / 2.0)), size: CGSize(width: ceil(elapsedSize.width), height: ceil(elapsedSize.height)))
        if position >= timeline.duration {
            self.timelineTimer?.invalidate()
            self.timelineTimer = nil
        }
    }

    override func measure(width: CGFloat, transition: ComponentTransition) -> CGFloat {
        guard let content = self.content, let colors = self.colors, let strings = self.strings?.localFeatures.more.accounts else {
            return 0.0
        }
        let contentHeight: CGFloat = 76.0
        var timeline: MadLinksActivity.Timeline?
        if case let .music(music) = content {
            timeline = music.timeline
        }
        let height: CGFloat = timeline == nil ? contentHeight : contentHeight + 18.0
        let sideInset = ProfileInfoCardView.horizontalInset
        let artworkSize: CGFloat = 56.0
        let platformSize: CGFloat = 28.0
        let platform = content.platform
        let platformName = MadLinksPlatformInfo.name(platform)

        let eyebrow: String
        let title: String
        let subtitle: String
        switch content {
        case let .music(music):
            eyebrow = strings.nowListening
            title = music.title
            if !music.artist.isEmpty {
                subtitle = music.artist
            } else if let album = music.album, !album.isEmpty {
                subtitle = album
            } else {
                subtitle = platformName
            }
        case let .game(game):
            if let startedAt = game.startedAt {
                let minutes = max(0, Int((Int64(Date().timeIntervalSince1970) - startedAt) / 60))
                eyebrow = strings.playingFor(minutes)
            } else {
                eyebrow = strings.nowPlaying
            }
            title = game.name
            subtitle = platformName
        }

        self.eyebrowLabel.attributedText = NSAttributedString(string: eyebrow, font: Font.semibold(13.0), textColor: colors.accent)
        self.titleLabel.attributedText = NSAttributedString(string: title, font: Font.semibold(colors.fontSize), textColor: colors.primary)
        self.subtitleLabel.attributedText = NSAttributedString(string: subtitle, font: Font.regular(14.0), textColor: colors.secondary)

        if self.platformKey != platform {
            self.platformKey = platform
            self.platformView.image = nil
            MadLinksUI.setIcon(platform: platform, apply: { [weak self] image in
                if self?.platformKey == platform {
                    self?.platformView.image = image
                }
            })
        }

        let artwork = content.artwork
        let artworkKey = artwork ?? "platform:\(platform)"
        if self.artworkKey != artworkKey {
            self.artworkKey = artworkKey
            if let artwork {
                self.artworkView.image = MadLinksArtwork.shared.cached(url: artwork) ?? MadLinksUI.icon(platform)
                MadLinksArtwork.shared.load(url: artwork, completion: { [weak self] image in
                    if let image, self?.artworkKey == artworkKey {
                        self?.artworkView.image = image
                    }
                })
            } else {
                self.artworkView.image = nil
                MadLinksUI.setIcon(platform: platform, apply: { [weak self] image in
                    if self?.artworkKey == artworkKey {
                        self?.artworkView.image = image
                    }
                })
            }
        }

        self.arrowView.image = content.url == nil ? nil : MadLinksUI.externalArrowImage(color: colors.secondary)
        let arrowSize = self.arrowView.image?.size ?? CGSize()
        let arrowX = width - 18.0 - arrowSize.width
        let platformX = (self.arrowView.image == nil ? width - 16.0 : arrowX - 12.0) - platformSize

        let textLeft = sideInset + artworkSize + 12.0
        let textWidth = max(1.0, platformX - 10.0 - textLeft)
        let measure: (UILabel) -> CGSize = { label in
            let size = label.sizeThatFits(CGSize(width: textWidth, height: 100.0))
            return CGSize(width: min(textWidth, ceil(size.width)), height: ceil(size.height))
        }
        let eyebrowSize = measure(self.eyebrowLabel)
        let titleSize = measure(self.titleLabel)
        let subtitleSize = measure(self.subtitleLabel)

        self.artworkView.frame = CGRect(x: sideInset, y: floorToScreenPixels((contentHeight - artworkSize) / 2.0), width: artworkSize, height: artworkSize)
        let textHeight = eyebrowSize.height + titleSize.height + subtitleSize.height + 2.0
        var textY = floorToScreenPixels((contentHeight - textHeight) / 2.0)
        self.eyebrowLabel.frame = CGRect(origin: CGPoint(x: textLeft, y: textY), size: eyebrowSize)
        textY += eyebrowSize.height + 1.0
        self.titleLabel.frame = CGRect(origin: CGPoint(x: textLeft, y: textY), size: titleSize)
        textY += titleSize.height + 1.0
        self.subtitleLabel.frame = CGRect(origin: CGPoint(x: textLeft, y: textY), size: subtitleSize)
        self.platformView.frame = CGRect(x: platformX, y: floorToScreenPixels((contentHeight - platformSize) / 2.0), width: platformSize, height: platformSize)
        if self.arrowView.image != nil {
            self.arrowView.isHidden = false
            self.arrowView.frame = CGRect(origin: CGPoint(x: arrowX, y: floorToScreenPixels((contentHeight - arrowSize.height) / 2.0)), size: arrowSize)
        } else {
            self.arrowView.isHidden = true
        }

        self.timeline = timeline
        if let timeline {
            let timeColor = colors.secondary
            self.durationLabel.attributedText = NSAttributedString(string: MadLinksActivity.Timeline.format(timeline.duration), font: Font.with(size: 11.0, traits: .monospacedNumbers), textColor: timeColor)
            let durationSize = self.durationLabel.sizeThatFits(CGSize(width: 80.0, height: 20.0))
            let labelWidth = max(ceil(durationSize.width), 30.0)
            let rightEdge = width - 16.0
            let centerY = contentHeight + 4.0
            self.durationLabel.frame = CGRect(origin: CGPoint(x: rightEdge - ceil(durationSize.width), y: floorToScreenPixels(centerY - ceil(durationSize.height) / 2.0)), size: CGSize(width: ceil(durationSize.width), height: ceil(durationSize.height)))
            let barLeft = sideInset + labelWidth + 8.0
            let barFrame = CGRect(x: barLeft, y: floorToScreenPixels(centerY - 1.5), width: max(1.0, rightEdge - labelWidth - 8.0 - barLeft), height: 3.0)
            self.trackView.frame = barFrame
            self.trackView.backgroundColor = colors.secondary.withAlphaComponent(0.25)
            self.fillView.backgroundColor = colors.accent
            self.timelineLayout = (barFrame, sideInset, centerY, timeColor)
            self.trackView.isHidden = false
            self.fillView.isHidden = false
            self.elapsedLabel.isHidden = false
            self.durationLabel.isHidden = false
            self.updateTimelineProgress()
            if self.timelineTimer == nil && timeline.position(at: Date().timeIntervalSince1970) < timeline.duration {
                let timer = Foundation.Timer(timeInterval: 1.0, repeats: true, block: { [weak self] _ in
                    self?.updateTimelineProgress()
                })
                RunLoop.main.add(timer, forMode: .common)
                self.timelineTimer = timer
            }
        } else {
            self.timelineTimer?.invalidate()
            self.timelineTimer = nil
            self.timelineLayout = nil
            self.trackView.isHidden = true
            self.fillView.isHidden = true
            self.elapsedLabel.isHidden = true
            self.durationLabel.isHidden = true
        }
        return height
    }
}
