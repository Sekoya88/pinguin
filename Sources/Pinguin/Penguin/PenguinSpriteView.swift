import SwiftUI

struct PenguinSpriteView: View {
    var state: PenguinState
    var facingLeft: Bool
    var isWalking: Bool

    @StateObject private var animator = PenguinAnimator()
    @State private var displaySize = PenguinSpriteCatalog.preferredDisplaySize

    var body: some View {
        PenguinSpriteImageViewFlipped(
            image: PenguinSpriteCatalog.image(for: animator.currentSprite),
            displaySize: displaySize,
            facingLeft: facingLeft
        )
        .frame(width: displaySize.width, height: displaySize.height)
        .animation(.easeInOut(duration: 0.12), value: displaySize)
        .onAppear {
            PenguinSpriteCatalog.preload()
            displaySize = PenguinSpriteCatalog.displaySize(for: animator.currentSprite)
            animator.apply(state: state, isWalking: isWalking)
            animator.start()
        }
        .onDisappear { animator.stop() }
        .onChange(of: state) { _, _ in
            animator.apply(state: state, isWalking: isWalking)
        }
        .onChange(of: isWalking) { _, _ in
            animator.apply(state: state, isWalking: isWalking)
        }
        .onChange(of: animator.currentSprite) { _, sprite in
            let next = PenguinSpriteCatalog.displaySize(for: sprite)
            if displaySize != next { displaySize = next }
        }
    }
}
