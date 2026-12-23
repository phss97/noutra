import AppKit
import CoreText
import SwiftUI

/// Only the Noutra wordmark uses Plus Jakarta Sans. Register it for this process.
struct NoutraWordmark: View {
    let size: CGFloat
    private static let face = "PlusJakartaSans-Regular_Bold"

    private static let available: Bool = {
        var url = Bundle.main.url(forResource: "PlusJakartaSans", withExtension: "ttf", subdirectory: "Fonts")
        #if SWIFT_PACKAGE
        if url == nil {
            url = Bundle.module.url(forResource: "PlusJakartaSans", withExtension: "ttf", subdirectory: "Fonts")
        }
        #else
        // The standalone icon generator runs before the app is packaged.
        if url == nil {
            url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("Fonts/PlusJakartaSans.ttf")
        }
        #endif
        guard let url else { return false }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return NSFont(name: face, size: 16) != nil
    }()

    var body: some View {
        Text("Noutra")
            .font(Self.available ? .custom(Self.face, fixedSize: size) : .system(size: size, weight: .bold))
            .tracking(-0.046 * size)
            .fixedSize()
    }
}

private extension LinearGradient {
    static func iris(_ values: [Int]) -> LinearGradient {
        let colors = values.map {
            Color(.sRGB, red: Double(($0 >> 16) & 255) / 255,
                  green: Double(($0 >> 8) & 255) / 255, blue: Double($0 & 255) / 255)
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// Both paths share the 420-unit artboard. The right bubble has a lighter, narrower foot.
private struct Bubble: Shape {
    let right: Bool
    func path(in rect: CGRect) -> Path {
        var p = Path()
        func m(_ x: CGFloat, _ y: CGFloat) { p.move(to: CGPoint(x: x, y: y)) }
        func l(_ x: CGFloat, _ y: CGFloat) { p.addLine(to: CGPoint(x: x, y: y)) }
        func c(_ a: CGFloat, _ b: CGFloat, _ d: CGFloat, _ e: CGFloat, _ x: CGFloat, _ y: CGFloat) {
            p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: a, y: b), control2: CGPoint(x: d, y: e))
        }
        if right {
            m(420, 0)
            l(387, 76)
            c(406, 90, 415.5, 109, 415.5, 135)
            l(415.5, 277)
            c(415.5, 307, 400, 332, 378, 343)
            c(363, 351, 345, 345, 336, 330)
            l(206, 107)
            c(194, 87, 208, 62, 233, 62)
            l(323, 62)
        } else {
            m(10, 420)
            l(42, 345)
            c(17, 333, 5, 311, 5, 281)
            l(5, 142)
            c(5, 99, 37, 67, 82, 67)
            c(101, 67, 109, 76, 122, 98)
            l(242, 301)
            c(256, 325, 238, 352, 213, 352)
            l(110, 352)
        }
        p.closeSubpath()
        let s = min(rect.width, rect.height) / 420
        return p.applying(CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: rect.minX, ty: rect.minY))
    }
}

public struct NoutraAppIconView: View {
    public let size: CGFloat
    public let fullBleed: Bool

    public init(size: CGFloat = 64, fullBleed: Bool = false) {
        self.size = size
        self.fullBleed = fullBleed
    }

    public var body: some View {
        let tile = RoundedRectangle(cornerRadius: fullBleed ? 0 : size * 0.225, style: .continuous)
        let mark = size * 0.695
        ZStack {
            tile.fill(LinearGradient.iris([0xFFFFFF, 0xF5F6FF, 0xD9DEF1]))
            if !fullBleed {
                tile.strokeBorder(
                    LinearGradient(colors: [.black.opacity(0.08), .white.opacity(0.12), .black.opacity(0.12)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: size * 0.005
                )
            }
            ForEach([false, true], id: \.self) { right in
                let bubble = Bubble(right: right)
                let colors = right ? [0xFD8BEF, 0xB258FF, 0x6936E5] : [0x54BBFF, 0x3463FF, 0x2732C9]
                bubble.fill(LinearGradient.iris(colors))
                    .overlay {
                        bubble.stroke(
                            LinearGradient(colors: [.white.opacity(0.46), .white.opacity(0.03), .black.opacity(0.13)],
                                           startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: mark * 0.013, lineJoin: .round)
                        ).clipShape(bubble)
                    }
                    .frame(width: mark, height: mark)
                    .shadow(color: .black.opacity(0.12), radius: mark * 0.035, y: mark * 0.024)
            }
        }
        .frame(width: size, height: size)
    }
}

public struct NoutraTemplateMarkView: View {
    public let size: CGFloat

    public init(size: CGFloat = 16) {
        self.size = size
    }

    public var body: some View {
        Image(nsImage: NoutraBrandIcon.templateImage(pointSize: size))
            .renderingMode(.template)
            .interpolation(.high)
            .resizable()
            .frame(width: size, height: size)
    }
}

public enum NoutraBrandIcon {
    /// Returns a dynamic vector-backed `NSImage` with `isTemplate = true` for `MenuBarExtra` and monochrome UI slots.
    public static func menuBarTemplateImage() -> NSImage {
        templateImage(pointSize: 18)
    }

    public static func templateImage(pointSize: CGFloat = 18) -> NSImage {
        let targetSize = NSSize(width: pointSize, height: pointSize)
        let image = NSImage(size: targetSize)
        for scaleFactor in [1, 2, 3] {
            let pixelDim = max(1, Int((pointSize * CGFloat(scaleFactor)).rounded()))
            if let cgImage = renderTemplateCGImage(pixelSize: pixelDim) {
                let rep = NSBitmapImageRep(cgImage: cgImage)
                rep.size = targetSize
                image.addRepresentation(rep)
            }
        }
        image.isTemplate = true
        return image
    }

    public static func renderTemplateCGImage(pixelSize: Int) -> CGImage? {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: pixelSize,
            height: pixelSize,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        // Flip to top-left origin so coordinates match SwiftUI's coordinate system
        ctx.translateBy(x: 0, y: CGFloat(pixelSize))
        ctx.scaleBy(x: 1, y: -1)

        drawTemplateMark(in: ctx, size: CGSize(width: pixelSize, height: pixelSize))
        return ctx.makeImage()
    }

    public static func drawTemplateMark(in ctx: CGContext, size: CGSize) {
        let inset = min(size.width, size.height) * 0.045
        let box = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.setFillColor(NSColor.black.cgColor)
        for right in [false, true] {
            ctx.addPath(Bubble(right: right).path(in: box).cgPath)
            ctx.fillPath()
        }
    }
}
