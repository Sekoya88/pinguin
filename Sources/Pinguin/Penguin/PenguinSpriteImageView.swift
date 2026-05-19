import AppKit
import SwiftUI

/// Affiche le sprite entier (corps complet), sans rognage.
struct PenguinSpriteImageView: NSViewRepresentable {
    var image: NSImage?
    var displaySize: CGSize

    func makeNSView(context: Context) -> NSImageView {
        let view = NSImageView()
        view.imageScaling = .scaleProportionallyDown
        view.imageAlignment = .alignCenter
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.clear.cgColor
        return view
    }

    func updateNSView(_ view: NSImageView, context: Context) {
        view.image = image
    }

    @available(macOS 13, *)
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSImageView, context: Context) -> CGSize? {
        displaySize
    }
}

struct PenguinSpriteImageViewFlipped: View {
    var image: NSImage?
    var displaySize: CGSize
    var facingLeft: Bool

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .aspectRatio(contentMode: .fit)
            } else {
                Color.clear
            }
        }
        .frame(width: displaySize.width, height: displaySize.height)
        .scaleEffect(x: facingLeft ? -1 : 1, y: 1)
    }
}
