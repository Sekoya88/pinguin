import AppKit
import SwiftUI

struct PenguinDragView: NSViewRepresentable {
    var onDragStart: (NSEvent) -> Void
    var onDrag: (NSEvent) -> Void
    var onDragEnd: () -> Void
    var onDoubleClick: () -> Void

    func makeNSView(context: Context) -> DragNSView {
        let view = DragNSView()
        view.onDragStart = onDragStart
        view.onDrag = onDrag
        view.onDragEnd = onDragEnd
        view.onDoubleClick = onDoubleClick
        return view
    }

    func updateNSView(_ nsView: DragNSView, context: Context) {
        nsView.onDragStart = onDragStart
        nsView.onDrag = onDrag
        nsView.onDragEnd = onDragEnd
        nsView.onDoubleClick = onDoubleClick
    }
}

final class DragNSView: NSView {
    var onDragStart: ((NSEvent) -> Void)?
    var onDrag: ((NSEvent) -> Void)?
    var onDragEnd: (() -> Void)?
    var onDoubleClick: (() -> Void)?

    private var isDragging = false
    private let dragThreshold: CGFloat = 5

    override func mouseDown(with event: NSEvent) {
        if event.clickCount >= 2 {
            isDragging = false
            onDoubleClick?()
            return
        }
        isDragging = false
        onDragStart?(event)
    }

    override func mouseDragged(with event: NSEvent) {
        if abs(event.deltaX) + abs(event.deltaY) > dragThreshold || isDragging {
            isDragging = true
            onDrag?(event)
        }
    }

    override func mouseUp(with event: NSEvent) {
        if isDragging {
            onDragEnd?()
        }
        isDragging = false
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
