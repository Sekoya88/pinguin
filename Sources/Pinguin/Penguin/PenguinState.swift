enum PenguinState: Equatable {
    case idle
    case wave
    case think
    case talk
}

enum PenguinEvent: Equatable {
    case tapWave
    case animationEnded
    case startThinking
    case startTalking
    case stopTalking
}
