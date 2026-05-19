import AppKit

enum PanelLayout {
    case penguinOnly
    case chatBubble
    case chatExpanded

    @MainActor
    var size: NSSize {
        switch self {
        case .penguinOnly:
            let s = PenguinDisplayMetrics.panelSize
            return NSSize(width: s.width, height: s.height)
        case .chatBubble: return NSSize(width: 300, height: 268)
        case .chatExpanded: return NSSize(width: 380, height: 520)
        }
    }
}

@MainActor
final class FloatingPanelController {
    private let panel: KeyablePanel
    private var dragStartOrigin: NSPoint = .zero
    private var dragStartMouse: NSPoint = .zero
    private(set) var layout: PanelLayout = .penguinOnly
    private(set) var isChatOpen = false

    var panelOrigin: NSPoint { panel.frame.origin }
    var currentSize: NSSize { panel.frame.size }

    init(contentView: NSView) {
        panel = KeyablePanel(
            contentRect: Self.frame(for: .penguinOnly, origin: nil),
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hasShadow = false
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.ignoresMouseEvents = false
        panel.contentView = contentView

        if restorePosition(), !isOnAnyScreen(panel.frame) {
            clearSavedPosition()
        }
        if !isOnAnyScreen(panel.frame) {
            resetPosition()
        }
    }

    func show() {
        if !isOnAnyScreen(panel.frame) {
            resetPosition()
        }
        panel.orderFrontRegardless()
        focusPanel()
    }

    func focusPanel() {
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func hide() {
        panel.orderOut(nil)
    }

    var isVisible: Bool {
        panel.isVisible
    }

    func setChatOpen(_ open: Bool) {
        isChatOpen = open
        if open {
            focusPanel()
        }
    }

    func setLayout(_ newLayout: PanelLayout) {
        guard newLayout != layout else { return }
        let old = panel.frame
        layout = newLayout
        let size = newLayout.size
        let origin = NSPoint(x: old.origin.x, y: old.origin.y)
        let frame = NSRect(origin: origin, size: size)
        panel.setFrame(frame, display: true, animate: true)
        persistPosition(frame.origin)
    }

    func setOrigin(_ origin: NSPoint) {
        var frame = panel.frame
        frame.origin = origin
        panel.setFrame(frame, display: true)
        persistPosition(origin)
    }

    func beginDrag(with event: NSEvent) {
        dragStartOrigin = panel.frame.origin
        dragStartMouse = NSEvent.mouseLocation
    }

    func drag(with event: NSEvent) {
        let current = NSEvent.mouseLocation
        let dx = current.x - dragStartMouse.x
        let dy = current.y - dragStartMouse.y
        var frame = panel.frame
        frame.origin = NSPoint(x: dragStartOrigin.x + dx, y: dragStartOrigin.y + dy)
        panel.setFrame(frame, display: true)
        persistPosition(frame.origin)
    }

    func resetPosition() {
        guard let screen = NSScreen.main else { return }
        let frame = Self.frame(for: layout, origin: nil, screen: screen)
        panel.setFrame(frame, display: true)
        persistPosition(frame.origin)
    }

    @discardableResult
    private func restorePosition() -> Bool {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: "panelOriginX") != nil else { return false }
        let x = defaults.double(forKey: "panelOriginX")
        let y = defaults.double(forKey: "panelOriginY")
        let frame = Self.frame(for: layout, origin: NSPoint(x: x, y: y))
        panel.setFrame(frame, display: false)
        return true
    }

    private func clearSavedPosition() {
        UserDefaults.standard.removeObject(forKey: "panelOriginX")
        UserDefaults.standard.removeObject(forKey: "panelOriginY")
    }

    private func persistPosition(_ origin: NSPoint) {
        let defaults = UserDefaults.standard
        defaults.set(origin.x, forKey: "panelOriginX")
        defaults.set(origin.y, forKey: "panelOriginY")
    }

    private func isOnAnyScreen(_ frame: NSRect) -> Bool {
        let test = NSRect(x: frame.midX, y: frame.midY, width: 1, height: 1)
        return NSScreen.screens.contains { $0.visibleFrame.intersects(test) }
    }

    private static func frame(for layout: PanelLayout, origin: NSPoint?, screen: NSScreen? = NSScreen.main) -> NSRect {
        let size = layout.size
        let resolvedOrigin: NSPoint
        if let origin {
            resolvedOrigin = origin
        } else if let screen {
            resolvedOrigin = NSPoint(
                x: screen.visibleFrame.midX - size.width / 2,
                y: screen.visibleFrame.midY - size.height / 2
            )
        } else {
            resolvedOrigin = NSPoint(x: 200, y: 200)
        }
        return NSRect(origin: resolvedOrigin, size: size)
    }
}
