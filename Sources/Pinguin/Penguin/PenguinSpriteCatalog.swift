import AppKit
import CoreGraphics

/// 3 frames — idle, blink, walk.
enum PenguinSpriteSet: String, CaseIterable {
    case idle
    case blink
    case walk

    var fileName: String { rawValue }

    static let all: [PenguinSpriteSet] = [.idle, .blink, .walk]
}

/// Profil visible du pingouin (bbox alpha) + taille d'affichage en points.
struct PenguinSpriteLayout: Equatable {
    let image: NSImage
    /// Contenu opaque en coordonnées points (origine bas-gauche, comme AppKit).
    let contentRect: CGRect
    let displaySize: CGSize

    var contentWidth: CGFloat { contentRect.width }
    var contentHeight: CGFloat { contentRect.height }
}

@MainActor
enum PenguinSpriteCatalog {
    private static var layouts: [String: PenguinSpriteLayout] = [:]
    private static var unionContentRect: CGRect = .zero
    private static var defaultDisplaySize: CGSize = CGSize(width: 110, height: 120)
    private static let maxBodyHeight: CGFloat = 120
    private static let displayPadding: CGFloat = 6

    static var panelContentSize: CGSize {
        CGSize(
            width: defaultDisplaySize.width + displayPadding * 2,
            height: defaultDisplaySize.height + displayPadding * 2
        )
    }

    static func preload() {
        layouts.removeAll()
        var ok = 0
        var union: CGRect?
        for sprite in PenguinSpriteSet.all {
            guard let layout = loadLayout(for: sprite) else { continue }
            layouts[sprite.fileName] = layout
            ok += 1
            union = union.map { $0.union(layout.contentRect) } ?? layout.contentRect
        }
        if let union {
            unionContentRect = union
            defaultDisplaySize = displaySize(forContent: union)
        }
        PenguinLayoutCache.displaySize = defaultDisplaySize
        PenguinLayoutCache.panelSize = panelContentSize
        fputs("🐧 Frames: \(ok)/3 · affichage \(Int(defaultDisplaySize.width))×\(Int(defaultDisplaySize.height))pt · panel \(Int(PenguinLayoutCache.panelSize.width))×\(Int(PenguinLayoutCache.panelSize.height))pt\n", stderr)
    }

    static func layout(for sprite: PenguinSpriteSet) -> PenguinSpriteLayout? {
        layouts[sprite.fileName]
    }

    static func image(for sprite: PenguinSpriteSet) -> NSImage? {
        layout(for: sprite)?.image
    }

    static func displaySize(for sprite: PenguinSpriteSet) -> CGSize {
        guard let layout = layout(for: sprite) else { return defaultDisplaySize }
        return displaySize(forContent: layout.contentRect)
    }

    static var preferredDisplaySize: CGSize { defaultDisplaySize }

    // MARK: - Chargement

    private static func loadLayout(for sprite: PenguinSpriteSet) -> PenguinSpriteLayout? {
        let name = sprite.fileName
        guard let url = pngURL(for: name), let img = NSImage(contentsOf: url) else {
            fputs("🐧 manquant: \(name).png\n", stderr)
            return nil
        }
        img.isTemplate = false

        guard let rep = img.representations.first as? NSBitmapImageRep else {
            return nil
        }

        // Taille points native (évite zoom Retina : ne pas confondre px et pt).
        img.size = rep.size

        guard let contentPx = alphaBoundsPixels(in: rep) else {
            let full = CGRect(origin: .zero, size: img.size)
            return PenguinSpriteLayout(
                image: img,
                contentRect: full,
                displaySize: displaySize(forContent: full)
            )
        }

        let contentPt = pixelsToPoints(rect: contentPx, rep: rep, imageHeightPoints: img.size.height)
        return PenguinSpriteLayout(
            image: img,
            contentRect: contentPt,
            displaySize: displaySize(forContent: contentPt)
        )
    }

    private static func displaySize(forContent rect: CGRect) -> CGSize {
        guard rect.width > 0, rect.height > 0 else {
            return CGSize(width: maxBodyHeight, height: maxBodyHeight)
        }
        let scale = maxBodyHeight / rect.height
        return CGSize(width: rect.width * scale, height: maxBodyHeight)
    }

  private static func pngURL(for name: String) -> URL? {
        if let res = Bundle.main.resourceURL {
            let flat = res.appendingPathComponent("PenguinSprites/\(name).png")
            if FileManager.default.fileExists(atPath: flat.path) { return flat }
        }
        if let bundleURL = Bundle.main.url(forResource: "Pinguin_Pinguin", withExtension: "bundle"),
           let bundle = Bundle(url: bundleURL),
           let u = bundle.url(forResource: name, withExtension: "png") {
            return u
        }
        return Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "PenguinSprites")
            ?? Bundle.module.url(forResource: name, withExtension: "png")
    }

    private static func alphaBoundsPixels(in rep: NSBitmapImageRep) -> CGRect? {
        guard let data = rep.bitmapData else { return nil }
        let w = rep.pixelsWide
        let h = rep.pixelsHigh
        guard w > 0, h > 0 else { return nil }

        let bpr = rep.bytesPerRow
        let bpp = max(1, rep.bitsPerPixel / 8)
        let alphaIndex = bpp >= 4 ? 3 : -1
        guard alphaIndex >= 0 else { return nil }

        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h {
            let row = data.advanced(by: y * bpr)
            for x in 0..<w {
                let a = row.advanced(by: x * bpp + alphaIndex).pointee
                if a > 24 {
                    minX = min(minX, x)
                    maxX = max(maxX, x)
                    minY = min(minY, y)
                    maxY = max(maxY, y)
                }
            }
        }
        guard maxX >= minX, maxY >= minY else { return nil }
        // PIL / CG : origine en haut ; on garde en pixels top-left pour conversion.
        return CGRect(
            x: CGFloat(minX),
            y: CGFloat(minY),
            width: CGFloat(maxX - minX + 1),
            height: CGFloat(maxY - minY + 1)
        )
    }

    /// Pixels (top-left) → points AppKit (bottom-left).
    private static func pixelsToPoints(
        rect: CGRect,
        rep: NSBitmapImageRep,
        imageHeightPoints: CGFloat
    ) -> CGRect {
        let pw = CGFloat(rep.pixelsWide)
        let ph = CGFloat(rep.pixelsHigh)
        guard pw > 0, ph > 0, imageHeightPoints > 0 else { return rect }

        let sx = rep.size.width / pw
        let sy = imageHeightPoints / ph

        let x = rect.minX * sx
        let w = rect.width * sx
        let h = rect.height * sy
        let y = imageHeightPoints - (rect.minY + rect.height) * sy
        return CGRect(x: x, y: y, width: w, height: h)
    }
}
