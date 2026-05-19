import AppKit
import SwiftUI

@MainActor
final class RootViewModel: ObservableObject {
    @Published var stateMachine = PenguinStateMachine()
    @Published var facingLeft = false
    @Published var isWalking = false

    var onDragStart: ((NSEvent) -> Void)?
    var onDrag: ((NSEvent) -> Void)?

    func send(_ event: PenguinEvent) {
        stateMachine.send(event)
    }

    func wave() {
        guard stateMachine.state == .idle else { return }
        send(.tapWave)
    }

    func animationEnded() {
        send(.animationEnded)
    }

    /// Coucou spontané au repos (moins souvent).
    func startIdleLife() {
        Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 35...55)))
                guard stateMachine.state == .idle, !isWalking else { continue }
                wave()
            }
        }
    }
}
