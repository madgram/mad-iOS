import UIKit
import SwiftSignalKit
import UIKitRuntimeUtils
import TelegramUIPreferences

public final class MadStreamerGuard {
    public static let shared = MadStreamerGuard()
    public static let didChangeNotification = Notification.Name("MadStreamerGuard.didChange")

    private let layers = NSMapTable<CALayer, NSString>(keyOptions: .weakMemory, valueOptions: .strongMemory)
    private let protectedLayers = NSHashTable<CALayer>.weakObjects()
    private var observers: [NSObjectProtocol] = []
    private var blurView: UIVisualEffectView?
    public private(set) var isActive = false

    private init() {
        let center = NotificationCenter.default
        for name in [UIScreen.capturedDidChangeNotification, UIScreen.didConnectNotification, UIScreen.didDisconnectNotification, InterfaceTuningSettingsStore.didChangeNotification, UIApplication.didBecomeActiveNotification] {
            self.observers.append(center.addObserver(forName: name, object: nil, queue: .main, using: { [weak self] _ in
                self?.update()
            }))
        }
    }

    public func start() {
        self.update()
    }

    public func isHiding(_ category: MadSubToggle) -> Bool {
        return self.isActive && InterfaceTuningSettingsStore.shared.cached.sub(category)
    }

    public func register(_ layer: CALayer, _ category: MadSubToggle) {
        assert(Thread.isMainThread)
        self.layers.setObject(category.rawValue as NSString, forKey: layer)
        self.apply(layer, category: category)
    }

    public func signal() -> Signal<Bool, NoError> {
        return Signal { subscriber in
            subscriber.putNext(MadStreamerGuard.shared.isActive)
            let observer = NotificationCenter.default.addObserver(forName: MadStreamerGuard.didChangeNotification, object: nil, queue: nil, using: { _ in
                subscriber.putNext(MadStreamerGuard.shared.isActive)
            })
            return ActionDisposable {
                NotificationCenter.default.removeObserver(observer)
            }
        }
        |> distinctUntilChanged
    }

    private func computeActive() -> Bool {
        let settings = InterfaceTuningSettingsStore.shared.cached
        guard settings.streamerMode else {
            return false
        }
        let external = UIScreen.screens.count > 1
        if external && settings.sub(.streamerAirPlay) {
            return true
        }
        if !external && UIScreen.main.isCaptured && settings.sub(.streamerRecording) {
            return true
        }
        return false
    }

    private func shouldProtect(_ category: MadSubToggle) -> Bool {
        let settings = InterfaceTuningSettingsStore.shared.cached
        return self.isActive && !settings.streamerBlur && settings.sub(category)
    }

    private func apply(_ layer: CALayer, category: MadSubToggle) {
        let protect = self.shouldProtect(category)
        if protect {
            if !self.protectedLayers.contains(layer) {
                self.protectedLayers.add(layer)
                setLayerDisableScreenshots(layer, true)
            }
        } else if self.protectedLayers.contains(layer) {
            self.protectedLayers.remove(layer)
            setLayerDisableScreenshots(layer, false)
        }
    }

    private func update() {
        let active = self.computeActive()
        let changed = active != self.isActive
        self.isActive = active
        let enumerator = self.layers.keyEnumerator()
        while let layer = enumerator.nextObject() as? CALayer {
            if let raw = self.layers.object(forKey: layer) as String?, let category = MadSubToggle(rawValue: raw) {
                self.apply(layer, category: category)
            }
        }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
        for window in windows where window.rootViewController != nil {
            for view in window.subviews {
                self.apply(view.layer, category: .streamerWholeScreen)
            }
        }
        let wantsBlur = active && InterfaceTuningSettingsStore.shared.cached.streamerBlur
        if wantsBlur {
            if self.blurView == nil, let window = windows.first(where: { $0.isKeyWindow }) ?? windows.first {
                let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .systemThickMaterial))
                blurView.frame = window.bounds
                blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
                blurView.isUserInteractionEnabled = false
                window.addSubview(blurView)
                self.blurView = blurView
            }
        } else if let blurView = self.blurView {
            self.blurView = nil
            blurView.removeFromSuperview()
        }
        if changed {
            NotificationCenter.default.post(name: MadStreamerGuard.didChangeNotification, object: nil)
        }
    }
}
