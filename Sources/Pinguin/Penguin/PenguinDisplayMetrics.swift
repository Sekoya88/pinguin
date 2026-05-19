import CoreGraphics

@MainActor
enum PenguinLayoutCache {
    static var displaySize: CGSize = CGSize(width: 110, height: 120)
    static var panelSize: CGSize = CGSize(width: 122, height: 132)
}

enum PenguinDisplayMetrics {
    @MainActor static var contentSize: CGSize { PenguinLayoutCache.displaySize }
    @MainActor static var panelSize: CGSize { PenguinLayoutCache.panelSize }
    @MainActor static var panelWidth: CGFloat { panelSize.width }
    @MainActor static var panelHeight: CGFloat { panelSize.height }
}
