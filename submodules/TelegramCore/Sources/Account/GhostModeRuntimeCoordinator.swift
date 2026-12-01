import Foundation
import Postbox
import SwiftSignalKit

public enum GhostModePresenceHold {
    private static let value = ValuePromise<Bool>(false, ignoreRepeated: true)

    public static func set(_ isHeld: Bool) {
        self.value.set(isHeld)
    }

    static var signal: Signal<Bool, NoError> {
        return self.value.get()
    }
}

public enum GhostModeVisiblePresence {
    public struct State: Equatable {
        public let isHidden: Bool
        public let isVisiblyOnline: Bool
        public let lastVisibleOnline: Int32?
    }

    private static let lock = NSLock()
    private static var states: [Int64: State] = [:]

    private static func key(_ accountPeerId: PeerId) -> String {
        return "mad.ghost.lastVisibleOnline.\(accountPeerId.toInt64())"
    }

    public static func state(accountPeerId: PeerId) -> State? {
        self.lock.lock()
        defer {
            self.lock.unlock()
        }
        return self.states[accountPeerId.toInt64()]
    }

    static func update(accountPeerId: PeerId, isHidden: Bool, isVisiblyOnline: Bool) {
        self.lock.lock()
        defer {
            self.lock.unlock()
        }
        let id = accountPeerId.toInt64()
        let defaults = UserDefaults.standard
        var lastVisibleOnline: Int32? = defaults.object(forKey: self.key(accountPeerId)) as? Int32
        let previous = self.states[id]
        if isVisiblyOnline || previous?.isVisiblyOnline == true {
            let now = Int32(Date().timeIntervalSince1970)
            lastVisibleOnline = now
            defaults.set(now, forKey: self.key(accountPeerId))
        }
        self.states[id] = State(isHidden: isHidden, isVisiblyOnline: isVisiblyOnline, lastVisibleOnline: lastVisibleOnline)
    }
}

final class GhostModeRuntimeCoordinator {
    private let queue = Queue()
    private let currentSettings = Atomic<GhostModeSettings>(value: .defaultSettings)
    private let temporaryOnlineValue = ValuePromise<Bool>(false, ignoreRepeated: true)
    private let settingsDisposable = MetaDisposable()
    private var offlineTimer: SwiftSignalKit.Timer?

    let settings: Signal<GhostModeSettings, NoError>

    var temporaryOnline: Signal<Bool, NoError> {
        return self.temporaryOnlineValue.get()
    }

    init(postbox: Postbox) {
        let settings = postbox.preferencesView(keys: [PreferencesKeys.ghostModeSettings])
        |> map { view -> GhostModeSettings in
            return view.values[PreferencesKeys.ghostModeSettings]?.get(GhostModeSettings.self) ?? .defaultSettings
        }
        |> distinctUntilChanged
        self.settings = settings
        self.settingsDisposable.set((settings
        |> deliverOn(self.queue)).start(next: { [weak self] settings in
            guard let self else {
                return
            }
            let _ = self.currentSettings.swap(settings)
            if !settings.hidesOnlineStatus {
                self.offlineTimer?.invalidate()
                self.offlineTimer = nil
                self.temporaryOnlineValue.set(false)
            }
        }))
    }

    deinit {
        self.settingsDisposable.dispose()
        self.offlineTimer?.invalidate()
    }

    func revealPresence() {
        self.queue.async { [weak self] in
            guard let self else {
                return
            }
            let settings = self.currentSettings.with { $0 }
            guard settings.hidesOnlineStatus else {
                return
            }
            self.temporaryOnlineValue.set(true)
            self.offlineTimer?.invalidate()
            self.offlineTimer = nil
            if settings.goOfflineAutomatically {
                let timer = SwiftSignalKit.Timer(timeout: 2.0, repeat: false, completion: { [weak self] in
                    self?.temporaryOnlineValue.set(false)
                }, queue: self.queue)
                self.offlineTimer = timer
                timer.start()
            }
        }
    }
}
