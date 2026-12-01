import Foundation
import UIKit
import AVFoundation
import SwiftSignalKit
import TelegramCore
import AccountContext
import ConvertOpusToAAC
import WebPBinding

private func madTopViewController() -> UIViewController? {
    let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
    var top = (windows.first(where: { $0.isKeyWindow }) ?? windows.first)?.rootViewController
    while let presented = top?.presentedViewController, !presented.isBeingDismissed {
        top = presented
    }
    return top
}

private func madShare(_ items: [Any]) {
    guard let top = madTopViewController() else {
        return
    }
    let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
    controller.popoverPresentationController?.sourceView = top.view
    controller.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 1.0, height: 1.0)
    top.present(controller, animated: true)
}

private func madMediaPath(context: AccountContext, message: EngineRawMessage, file: TelegramMediaFile) -> Signal<String?, NoError> {
    let fetch = freeMediaFileInteractiveFetched(account: context.account, userLocation: .peer(message.id.peerId), fileReference: .message(message: MessageReference(message), media: file))
    let data = context.engine.resources.data(id: EngineMediaResource.Id(file.resource.id))
    |> filter { $0.isComplete }
    |> take(1)
    |> map { data -> String? in
        return data.path
    }
    return Signal { subscriber in
        let fetchDisposable = fetch.start()
        let disposable = data.start(next: { value in
            subscriber.putNext(value)
        }, completed: {
            subscriber.putCompletion()
        })
        return ActionDisposable {
            fetchDisposable.dispose()
            disposable.dispose()
        }
    }
}

private func madTempURL(_ name: String) -> URL {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mad-export", isDirectory: true)
    let _ = try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let url = directory.appendingPathComponent(name)
    let _ = try? FileManager.default.removeItem(at: url)
    return url
}

func madExtractAudio(context: AccountContext, message: EngineRawMessage, file: TelegramMediaFile) {
    let baseName = "audio-\(message.id.id)"
    let _ = (madMediaPath(context: context, message: message, file: file)
    |> mapToSignal { path -> Signal<URL?, NoError> in
        guard let path else {
            return .single(nil)
        }
        if file.isVoice {
            let target = madTempURL(baseName + ".m4a")
            return convertOpusToAAC(sourcePath: path, allocateTempFile: {
                return target.path
            })
            |> map { result -> URL? in
                return result.flatMap { URL(fileURLWithPath: $0) }
            }
        }
        return Signal { subscriber in
            let source = madTempURL(baseName + ".mp4")
            let target = madTempURL(baseName + ".m4a")
            do {
                try FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: source)
            } catch {
                subscriber.putNext(nil)
                subscriber.putCompletion()
                return EmptyDisposable
            }
            guard let session = AVAssetExportSession(asset: AVURLAsset(url: source), presetName: AVAssetExportPresetAppleM4A) else {
                subscriber.putNext(nil)
                subscriber.putCompletion()
                return EmptyDisposable
            }
            session.outputURL = target
            session.outputFileType = .m4a
            session.exportAsynchronously {
                let _ = try? FileManager.default.removeItem(at: source)
                subscriber.putNext(session.status == .completed ? target : nil)
                subscriber.putCompletion()
            }
            return ActionDisposable {
                session.cancelExport()
            }
        }
    }
    |> deliverOnMainQueue).start(next: { url in
        if let url {
            madShare([url])
        }
    })
}

func madSaveSticker(context: AccountContext, message: EngineRawMessage, file: TelegramMediaFile) {
    let _ = (madMediaPath(context: context, message: message, file: file)
    |> deliverOnMainQueue).start(next: { path in
        guard let path, let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else {
            return
        }
        if !file.isAnimatedSticker && !file.isVideoSticker, let image = WebP.convert(fromWebP: data) ?? UIImage(data: data) {
            madShare([image])
            return
        }
        let ext = file.isAnimatedSticker ? "tgs" : "webm"
        let url = madTempURL("sticker-\(message.id.id).\(ext)")
        do {
            try data.write(to: url)
            madShare([url])
        } catch {
        }
    })
}
