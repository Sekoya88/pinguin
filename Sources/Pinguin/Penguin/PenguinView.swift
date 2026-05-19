import SwiftUI

struct PenguinView: View {
    @Binding var stateMachine: PenguinStateMachine
    var facingLeft: Bool
    var isWalking: Bool
    var onAnimationEnded: () -> Void

    @State private var waveTask: Task<Void, Never>?

    var body: some View {
        PenguinSpriteView(
            state: stateMachine.state,
            facingLeft: facingLeft,
            isWalking: isWalking
        )
            .scaleEffect(stateMachine.state == .wave ? 1.04 : 1.0)
            .animation(.spring(response: 0.35, dampingFraction: 0.55), value: stateMachine.state)
            .onChange(of: stateMachine.state) { _, newState in
                waveTask?.cancel()
                if newState == .wave {
                    let waveDuration = Double(PenguinAnimationClip.wave.frames.count)
                        * PenguinAnimationClip.wave.frameDuration * 1.8
                    waveTask = Task {
                        try? await Task.sleep(for: .seconds(waveDuration))
                        guard !Task.isCancelled else { return }
                        onAnimationEnded()
                    }
                }
            }
    }
}
