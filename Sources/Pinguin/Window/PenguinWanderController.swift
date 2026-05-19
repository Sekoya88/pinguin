import AppKit

/// Promenade par à-coups : pause longue, puis petit déplacement gauche/droite (≥ 5 s entre deux).
@MainActor
final class PenguinWanderController {
    var onFacingChange: ((Bool) -> Void)?
    var onWalkingChange: ((Bool) -> Void)?

    private weak var panelController: FloatingPanelController?
    private var wanderTask: Task<Void, Never>?
    private(set) var isPaused = false
    private(set) var facingLeft = false

    private let minInterval: TimeInterval = 5.0
    private let maxInterval: TimeInterval = 14.0

    func attach(to controller: FloatingPanelController) {
        panelController = controller
        start()
    }

    func pause() {
        isPaused = true
        setWalking(false)
    }

    func resume(after delay: TimeInterval = 0.8) {
        Task {
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            isPaused = false
        }
    }

    func start() {
        wanderTask?.cancel()
        wanderTask = Task { await wanderLoop() }
    }

    func stop() {
        wanderTask?.cancel()
        wanderTask = nil
        setWalking(false)
    }

    private func wanderLoop() async {
        while !Task.isCancelled {
            let wait = TimeInterval.random(in: minInterval...maxInterval)
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled, !isPaused else { continue }
            guard let controller = panelController, !controller.isChatOpen else {
                setWalking(false)
                continue
            }
            await performRandomBurst(on: controller)
        }
    }

    private func performRandomBurst(on controller: FloatingPanelController) async {
        let goLeft = Bool.random()
        updateFacing(goLeft: goLeft)
        setWalking(true)

        let distance = CGFloat.random(in: 32...88)
        let steps = Int.random(in: 18...32)
        let stepPx = (goLeft ? -1 : 1) * distance / CGFloat(steps)
        let stepDelay = TimeInterval.random(in: 0.038...0.052)

        for _ in 0..<steps {
            guard !Task.isCancelled, !isPaused else { break }
            guard !controller.isChatOpen else { break }

            var origin = controller.panelOrigin
            origin.x += stepPx

            if let clamped = clamp(origin: origin, size: controller.currentSize) {
                origin = clamped.origin
                if clamped.hitHorizontalEdge {
                    updateFacing(goLeft: stepPx < 0)
                }
            }

            controller.setOrigin(origin)
            try? await Task.sleep(for: .seconds(stepDelay))
        }

        setWalking(false)
    }

    private struct ClampResult {
        var origin: NSPoint
        var hitHorizontalEdge: Bool
    }

    private func clamp(origin: NSPoint, size: NSSize) -> ClampResult? {
        guard let screen = NSScreen.screens.first(where: {
            NSMouseInRect(NSPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2), $0.frame, false)
        }) ?? NSScreen.main else { return nil }

        let bounds = screen.visibleFrame
        var o = origin
        var hitX = false
        let margin: CGFloat = 8

        if o.x <= bounds.minX + margin {
            o.x = bounds.minX + margin
            hitX = true
        } else if o.x + size.width >= bounds.maxX - margin {
            o.x = bounds.maxX - size.width - margin
            hitX = true
        }

        if o.y <= bounds.minY + margin {
            o.y = bounds.minY + margin
        } else if o.y + size.height >= bounds.maxY - margin {
            o.y = bounds.maxY - size.height - margin
        }

        return ClampResult(origin: o, hitHorizontalEdge: hitX)
    }

    private func updateFacing(goLeft: Bool) {
        guard facingLeft != goLeft else { return }
        facingLeft = goLeft
        onFacingChange?(goLeft)
    }

    private func setWalking(_ walking: Bool) {
        onWalkingChange?(walking)
    }
}
