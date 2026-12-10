import Foundation
import AVFoundation

final class MadSilentKeepAlive {
    private final class AudioState {
        var engine: AVAudioEngine?
        var player: AVAudioPlayerNode?
        var shouldRun = false

        var isEngineRunning: Bool {
            return self.engine?.isRunning == true && self.player?.isPlaying == true
        }

        func startEngine() {
            guard self.shouldRun, self.engine == nil else {
                return
            }
            let session = AVAudioSession.sharedInstance()
            do {
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
                try session.setActive(true)
            } catch {
                return
            }
            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            engine.attach(player)
            guard let format = AVAudioFormat(standardFormatWithSampleRate: 22050.0, channels: 1), let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 22050) else {
                return
            }
            buffer.frameLength = 22050
            if let channel = buffer.floatChannelData?[0] {
                channel.update(repeating: 0.0, count: Int(buffer.frameLength))
            }
            engine.connect(player, to: engine.mainMixerNode, format: format)
            do {
                try engine.start()
            } catch {
                return
            }
            player.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
            player.play()
            self.engine = engine
            self.player = player
        }

        func stopEngine() {
            self.player?.stop()
            self.engine?.stop()
            self.player = nil
            self.engine = nil
        }
    }

    private let queue = DispatchQueue(label: "MadSilentKeepAlive", qos: .utility)
    private let audioState = AudioState()
    private var observers: [NSObjectProtocol] = []
    private var watchdog: DispatchSourceTimer?
    private var shouldRun = false
    private var engineIsRunning = false
    var onChange: (() -> Void)?

    var isRunning: Bool {
        return self.shouldRun && self.engineIsRunning
    }

    init() {
        let center = NotificationCenter.default
        self.observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil, using: { [weak self] notification in
            guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt, let type = AVAudioSession.InterruptionType(rawValue: raw) else {
                return
            }
            switch type {
            case .began:
                self?.handleInterruptionBegan()
            case .ended:
                self?.restartEngine()
            @unknown default:
                break
            }
        }))
        self.observers.append(center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil, using: { [weak self] _ in
            self?.restartEngine()
        }))
        self.observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange, object: nil, queue: nil, using: { [weak self] _ in
            self?.restartEngine()
        }))
    }

    deinit {
        self.watchdog?.cancel()
        for observer in self.observers {
            NotificationCenter.default.removeObserver(observer)
        }
        let audioState = self.audioState
        self.queue.async {
            audioState.shouldRun = false
            audioState.stopEngine()
        }
    }

    func start() {
        assert(Thread.isMainThread)
        guard !self.shouldRun else {
            return
        }
        self.shouldRun = true
        let audioState = self.audioState
        self.queue.async { [weak self] in
            audioState.shouldRun = true
            audioState.startEngine()
            self?.reportEngineState(audioState.isEngineRunning)
        }
        self.startWatchdog()
    }

    func stop() {
        assert(Thread.isMainThread)
        guard self.shouldRun else {
            return
        }
        self.shouldRun = false
        self.engineIsRunning = false
        self.watchdog?.cancel()
        self.watchdog = nil
        let audioState = self.audioState
        self.queue.async {
            audioState.shouldRun = false
            audioState.stopEngine()
            try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        }
    }

    private func startWatchdog() {
        self.watchdog?.cancel()
        let timer = DispatchSource.makeTimerSource(queue: self.queue)
        timer.schedule(deadline: .now() + 3.0, repeating: 3.0, leeway: .milliseconds(500))
        let audioState = self.audioState
        timer.setEventHandler { [weak self] in
            guard audioState.shouldRun else {
                return
            }
            if !audioState.isEngineRunning {
                audioState.stopEngine()
                audioState.startEngine()
            }
            self?.reportEngineState(audioState.isEngineRunning)
        }
        self.watchdog = timer
        timer.resume()
    }

    private func handleInterruptionBegan() {
        let markStopped: () -> Void = { [weak self] in
            guard let self, self.engineIsRunning else {
                return
            }
            self.engineIsRunning = false
            self.onChange?()
        }
        if Thread.isMainThread {
            markStopped()
        } else {
            DispatchQueue.main.async(execute: markStopped)
        }
        let audioState = self.audioState
        self.queue.async { [weak self] in
            audioState.stopEngine()
            self?.reportEngineState(audioState.isEngineRunning)
        }
    }

    private func restartEngine() {
        let audioState = self.audioState
        self.queue.async { [weak self] in
            guard audioState.shouldRun else {
                return
            }
            audioState.stopEngine()
            audioState.startEngine()
            self?.reportEngineState(audioState.isEngineRunning)
        }
    }

    private func reportEngineState(_ isEngineRunning: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self else {
                return
            }
            let updated = self.shouldRun && isEngineRunning
            if self.engineIsRunning == updated {
                return
            }
            self.engineIsRunning = updated
            self.onChange?()
        }
    }
}
