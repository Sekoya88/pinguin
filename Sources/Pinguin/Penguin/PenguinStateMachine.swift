struct PenguinStateMachine: Equatable {
    private(set) var state: PenguinState = .idle

    mutating func send(_ event: PenguinEvent) {
        switch (state, event) {
        case (.idle, .tapWave):
            state = .wave
        case (.wave, .animationEnded):
            state = .idle
        case (_, .startThinking):
            state = .think
        case (.think, .startTalking), (.idle, .startTalking):
            state = .talk
        case (.talk, .stopTalking), (.think, .stopTalking):
            state = .idle
        default:
            break
        }
    }

    var lottieAnimationName: String {
        switch state {
        case .idle, .think, .talk:
            return "penguin_idle"
        case .wave:
            return "penguin_wave"
        }
    }

    var loopsAnimation: Bool {
        state != .wave
    }
}
