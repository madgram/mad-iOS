import Foundation
import SwiftSignalKit
import AccountContext

final class MadSleepTimer {
    static let shared = MadSleepTimer()

    private var timer: SwiftSignalKit.Timer?
    private(set) var deadline: Double?
    private(set) var pauseAtTrackEnd = false
    var pause: (() -> Void)?

    var isActive: Bool {
        return self.deadline != nil || self.pauseAtTrackEnd
    }

    func set(minutes: Int) {
        self.cancel()
        self.deadline = CFAbsoluteTimeGetCurrent() + Double(minutes * 60)
        let timer = SwiftSignalKit.Timer(timeout: Double(minutes * 60), repeat: false, completion: { [weak self] in
            self?.fire()
        }, queue: .mainQueue())
        self.timer = timer
        timer.start()
    }

    func setAtTrackEnd() {
        self.cancel()
        self.pauseAtTrackEnd = true
    }

    func cancel() {
        self.timer?.invalidate()
        self.timer = nil
        self.deadline = nil
        self.pauseAtTrackEnd = false
    }

    func consumeTrackEnd() -> Bool {
        guard self.pauseAtTrackEnd else {
            return false
        }
        self.pauseAtTrackEnd = false
        return true
    }

    private func fire() {
        self.timer = nil
        self.deadline = nil
        self.pause?()
    }
}
