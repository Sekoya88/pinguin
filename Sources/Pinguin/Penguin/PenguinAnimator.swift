import Foundation

/// Animations calmes — 1 frame par clip, blink rare au repos.
enum PenguinAnimationClip: Equatable {
    case idle
    case walk
    case wave
    case think
    case talk

    var frames: [PenguinSpriteSet] {
        switch self {
        case .idle, .think: return [.idle]
        case .walk, .wave, .talk: return [.walk]
        }
    }

    var frameDuration: TimeInterval {
        switch self {
        case .idle: return 4.0
        case .walk: return 0.55
        case .wave: return 0.45
        case .think: return 2.5
        case .talk: return 0.5
        }
    }

    static func clip(state: PenguinState, isWalking: Bool) -> PenguinAnimationClip {
        if isWalking && state == .idle { return .walk }
        switch state {
        case .idle: return .idle
        case .wave: return .wave
        case .think: return .think
        case .talk: return .talk
        }
    }
}

@MainActor
final class PenguinAnimator: ObservableObject {
    @Published private(set) var frameIndex = 0
    @Published private(set) var clip: PenguinAnimationClip = .idle
    @Published private(set) var showBlink = false
    @Published private(set) var currentSprite: PenguinSpriteSet = .idle

    private var timer: Timer?
    private var blinkTimer: Timer?
    private var blinkOffTimer: Timer?

    private func syncCurrentSprite() {
        let next: PenguinSpriteSet
        if showBlink, clip == .idle {
            next = .blink
        } else {
            let f = clip.frames
            next = f.isEmpty ? .idle : f[frameIndex % f.count]
        }
        if currentSprite != next { currentSprite = next }
    }

    func apply(state: PenguinState, isWalking: Bool) {
        setClip(PenguinAnimationClip.clip(state: state, isWalking: isWalking))
    }

    func setClip(_ new: PenguinAnimationClip) {
        let changed = clip != new
        clip = new
        if changed {
            frameIndex = 0
            showBlink = false
        }
        syncCurrentSprite()
        restartTimer()
        restartBlinkTimer()
    }

    func start() {
        restartTimer()
        restartBlinkTimer()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        blinkTimer?.invalidate()
        blinkTimer = nil
        blinkOffTimer?.invalidate()
        blinkOffTimer = nil
    }

    private func restartTimer() {
        timer?.invalidate()
        let frames = clip.frames
        guard frames.count > 1 else {
            frameIndex = 0
            return
        }
        let d = clip.frameDuration
        timer = Timer.scheduledTimer(withTimeInterval: d, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let n = self.clip.frames.count
                guard n > 1 else { return }
                self.frameIndex = (self.frameIndex + 1) % n
                self.syncCurrentSprite()
            }
        }
        if let timer { RunLoop.main.add(timer, forMode: .common) }
    }

    /// Clignement rare au repos (~6–10 s).
    private func restartBlinkTimer() {
        blinkTimer?.invalidate()
        guard clip == .idle else { return }
        scheduleNextBlink()
    }

    private func scheduleNextBlink() {
        blinkOffTimer?.invalidate()
        let delay = TimeInterval.random(in: 6.0...10.0)
        blinkTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.clip == .idle else { return }
                self.showBlink = true
                self.syncCurrentSprite()
                self.blinkOffTimer = Timer.scheduledTimer(withTimeInterval: 0.14, repeats: false) { [weak self] _ in
                    Task { @MainActor in
                        guard let self else { return }
                        self.showBlink = false
                        self.syncCurrentSprite()
                        self.scheduleNextBlink()
                    }
                }
                if let t = self.blinkOffTimer { RunLoop.main.add(t, forMode: .common) }
            }
        }
        if let blinkTimer { RunLoop.main.add(blinkTimer, forMode: .common) }
    }
}
