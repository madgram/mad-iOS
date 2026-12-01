import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext
import TextFormat

private let madTextFileLanguages: [String: String] = [
    "swift": "swift", "py": "python", "js": "javascript", "mjs": "javascript", "ts": "typescript", "tsx": "tsx", "jsx": "jsx",
    "json": "json", "kt": "kotlin", "kts": "kotlin", "java": "java", "c": "c", "h": "c", "cpp": "cpp", "cc": "cpp", "hpp": "cpp",
    "m": "objectivec", "mm": "objectivec", "go": "go", "rs": "rust", "rb": "ruby", "php": "php", "sh": "bash", "zsh": "bash",
    "yml": "yaml", "yaml": "yaml", "xml": "xml", "html": "html", "css": "css", "scss": "scss", "sql": "sql", "lua": "lua",
    "dart": "dart", "cs": "csharp", "toml": "toml", "ini": "ini", "diff": "diff", "patch": "diff", "dockerfile": "docker"
]

private let madPlainTextExtensions: Set<String> = ["log", "txt", "csv", "conf", "cfg", "env", "gradle", "properties"]

func madTextFileIsSupported(fileName: String?, size: Int64?) -> Bool {
    guard let fileName else {
        return false
    }
    let ext = (fileName as NSString).pathExtension.lowercased()
    guard madTextFileLanguages[ext] != nil || madPlainTextExtensions.contains(ext) else {
        return false
    }
    return (size ?? 0) <= 4 * 1024 * 1024
}

final class MadTextFileScreen: ViewController {
    private let context: AccountContext
    private let file: TelegramMediaFile
    private let fileReference: FileMediaReference
    private let canShare: Bool
    private var presentationData: PresentationData
    private let textView = UITextView()
    private var disposable: Disposable?
    private var path: String?

    init(context: AccountContext, file: TelegramMediaFile, fileReference: FileMediaReference, canShare: Bool) {
        self.context = context
        self.file = file
        self.fileReference = fileReference
        self.canShare = canShare
        self.presentationData = context.sharedContext.currentPresentationData.with { $0 }
        super.init(navigationBarPresentationData: NavigationBarPresentationData(presentationData: self.presentationData))
        self.title = file.fileName
        self.statusBar.statusBarStyle = self.presentationData.theme.rootController.statusBarStyle.style
        if canShare {
            self.navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"), style: .plain, target: self, action: #selector(self.sharePressed))
        }
    }

    required init(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        self.disposable?.dispose()
    }

    override func loadDisplayNode() {
        super.loadDisplayNode()
        let theme = self.presentationData.theme
        self.displayNode.backgroundColor = theme.list.plainBackgroundColor
        self.textView.backgroundColor = .clear
        self.textView.isEditable = false
        self.textView.alwaysBounceVertical = true
        self.textView.textContainerInset = UIEdgeInsets(top: 12.0, left: 12.0, bottom: 24.0, right: 12.0)
        self.textView.font = UIFont.monospacedSystemFont(ofSize: 13.0, weight: .regular)
        self.textView.textColor = theme.list.itemPrimaryTextColor
        self.displayNode.view.addSubview(self.textView)
        self.load()
    }

    override func containerLayoutUpdated(_ layout: ContainerViewLayout, transition: ContainedViewLayoutTransition) {
        super.containerLayoutUpdated(layout, transition: transition)
        let top = self.navigationLayout(layout: layout).navigationFrame.maxY
        self.textView.frame = CGRect(x: layout.safeInsets.left, y: top, width: layout.size.width - layout.safeInsets.left - layout.safeInsets.right, height: layout.size.height - top)
        self.textView.contentInset.bottom = layout.intrinsicInsets.bottom
    }

    private func load() {
        let ext = ((self.file.fileName ?? "") as NSString).pathExtension.lowercased()
        let language = madTextFileLanguages[ext]
        let fetch = freeMediaFileInteractiveFetched(account: self.context.account, userLocation: .other, fileReference: self.fileReference)
        let data = self.context.engine.resources.data(id: EngineMediaResource.Id(self.file.resource.id))
        |> filter { $0.isComplete }
        |> take(1)
        let theme = self.presentationData.theme
        let baseFont = UIFont.monospacedSystemFont(ofSize: 13.0, weight: .regular)
        let fetchDisposable = fetch.start()
        self.disposable = (data
        |> mapToSignal { data -> Signal<(String?, String, CachedMessageSyntaxHighlight?), NoError> in
            guard let content = try? Data(contentsOf: URL(fileURLWithPath: data.path)) else {
                return .single((nil, "", nil))
            }
            let text = String(decoding: content, as: UTF8.self)
            if let language, (text as NSString).length <= 120_000 {
                return asyncStanaloneSyntaxHighlight(current: nil, specs: [CachedMessageSyntaxHighlight.Spec(language: language, text: text)])
                |> map { highlight -> (String?, String, CachedMessageSyntaxHighlight?) in
                    return (data.path, text, highlight)
                }
            }
            return .single((data.path, text, nil))
        }
        |> deliverOnMainQueue).start(next: { [weak self] path, text, highlight in
            fetchDisposable.dispose()
            guard let self else {
                return
            }
            self.path = path
            if let highlight, let language {
                let length = (text as NSString).length
                self.textView.attributedText = stringWithAppliedEntities(text, entities: [MessageTextEntity(range: 0 ..< length, type: .Pre(language: language))], baseColor: theme.list.itemPrimaryTextColor, linkColor: theme.list.itemAccentColor, baseFont: baseFont, linkFont: baseFont, boldFont: baseFont, italicFont: baseFont, boldItalicFont: baseFont, fixedFont: baseFont, blockQuoteFont: baseFont, message: nil, cachedMessageSyntaxHighlight: highlight)
            } else {
                self.textView.text = text
            }
        })
    }

    @objc private func sharePressed() {
        guard self.canShare, let path = self.path else {
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(self.file.fileName ?? "file.txt")
        let _ = try? FileManager.default.removeItem(at: url)
        guard let _ = try? FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: url) else {
            return
        }
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        controller.popoverPresentationController?.sourceView = self.view
        self.view.window?.rootViewController?.present(controller, animated: true)
    }
}
