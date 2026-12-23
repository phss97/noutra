import AppKit
import Foundation
import ImageIO
import SwiftUI

@MainActor
enum IconGeneratorMain {
    static func renderPNG(view: some View, pointSize: Int, scale: Int, to url: URL) throws {
        let pixelSize = pointSize * scale
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1.0
        renderer.proposedSize = ProposedViewSize(width: CGFloat(pixelSize), height: CGFloat(pixelSize))

        guard let cgImage = renderer.cgImage else {
            throw NSError(domain: "IconGen", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to rasterize icon at \(pixelSize)px"])
        }

        let bitmap = NSBitmapImageRep(cgImage: cgImage)
        bitmap.size = NSSize(width: pointSize, height: pointSize)
        guard let pngData = bitmap.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "IconGen", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG"])
        }
        try pngData.write(to: url)
    }

    static func generateICNS(outputICNS: URL, previewDir: URL?) throws {
        let fm = FileManager.default
        let tempIconset = fm.temporaryDirectory.appendingPathComponent("Noutra-\(UUID().uuidString).iconset", isDirectory: true)
        try fm.createDirectory(at: tempIconset, withIntermediateDirectories: true)
        defer {
            try? fm.removeItem(at: tempIconset)
        }

        let specs: [(name: String, points: Int, scale: Int)] = [
            ("icon_16x16.png", 16, 1),
            ("icon_16x16@2x.png", 16, 2),
            ("icon_32x32.png", 32, 1),
            ("icon_32x32@2x.png", 32, 2),
            ("icon_128x128.png", 128, 1),
            ("icon_128x128@2x.png", 128, 2),
            ("icon_256x256.png", 256, 1),
            ("icon_256x256@2x.png", 256, 2),
            ("icon_512x512.png", 512, 1),
            ("icon_512x512@2x.png", 512, 2)
        ]

        for spec in specs {
            let pixels = spec.points * spec.scale
            let iconView = NoutraAppIconView(size: CGFloat(pixels), fullBleed: true)
            try renderPNG(
                view: iconView,
                pointSize: spec.points,
                scale: spec.scale,
                to: tempIconset.appendingPathComponent(spec.name)
            )
        }

        try fm.createDirectory(at: outputICNS.deletingLastPathComponent(), withIntermediateDirectories: true)

        // iconutil maps each iconset filename to its own slot; CGImageDestination inferred slots
        // from pixel size and wrote duplicate entries for 16pt@2x and 32pt@1x.
        let iconutil = Process()
        iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
        iconutil.arguments = ["-c", "icns", tempIconset.path, "-o", outputICNS.path]
        try iconutil.run()
        iconutil.waitUntilExit()
        guard iconutil.terminationStatus == 0 else {
            throw NSError(domain: "IconGen", code: 5, userInfo: [NSLocalizedDescriptionKey: "iconutil failed while building \(outputICNS.path)"])
        }

        if let previewDir {
            try fm.createDirectory(at: previewDir, withIntermediateDirectories: true)
            let showcase = IconSystemShowcaseView()
            let renderer = ImageRenderer(content: showcase)
            renderer.scale = 2.0
            if let cgImage = renderer.cgImage {
                let rep = NSBitmapImageRep(cgImage: cgImage)
                if let data = rep.representation(using: .png, properties: [:]) {
                    try data.write(to: previewDir.appendingPathComponent("noutra-icon-showcase.png"))
                }
            }
        }
    }
}

private extension Color {
    init(rgb: Int) {
        self.init(.sRGB, red: Double((rgb >> 16) & 255) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

private struct PreviewMenuBar: View {
    let dark: Bool
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "wifi")
            NoutraTemplateMarkView(size: 18)
            Image(systemName: "battery.100")
            Text("Wed Nov 11  4:58 PM").font(.system(size: 12, weight: .medium))
        }
        .foregroundStyle(dark ? .white : .black.opacity(0.88))
        .frame(width: 260, height: 32)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color(rgb: dark ? 0x1c212e : 0xe8ecf4)))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.black.opacity(0.075)))
    }
}

private struct IconSystemShowcaseView: View {
    var body: some View {
        HStack(spacing: 36) {
            VStack(spacing: 9) {
                NoutraAppIconView(size: 220).shadow(color: .black.opacity(0.10), radius: 4, y: 3)
                NoutraWordmark(size: 25).foregroundStyle(Color(rgb: 0x171937)).frame(height: 33)
            }
            VStack(spacing: 16) {
                PreviewMenuBar(dark: true)
                PreviewMenuBar(dark: false)
                HStack(spacing: 0) {
                    VStack(spacing: 5) {
                        NoutraTemplateMarkView(size: 44).foregroundStyle(Color(rgb: 0x202122)).frame(height: 48)
                        Text("Menu Bar Mark")
                    }.frame(width: 92)
                    VStack(spacing: 5) {
                        NoutraAppIconView(size: 48)
                        Text("Settings 48pt")
                    }.frame(width: 88)
                    VStack(spacing: 5) {
                        NoutraAppIconView(size: 22).frame(height: 48)
                        Text("Popover 22pt")
                    }.frame(width: 80)
                }.padding(.top, 4).font(.system(size: 10)).foregroundStyle(Color(rgb: 0x686979))
            }.offset(y: -8)
        }.padding(32).background(.white).environment(\.colorScheme, .light)
    }
}

@main
struct GenerateIconCLI {
    @MainActor
    static func main() throws {
        let args = CommandLine.arguments
        guard args.count >= 2 else {
            fputs("Usage: generate-icon <output.icns> [preview-dir]\n", stderr)
            exit(1)
        }
        let icnsURL = URL(fileURLWithPath: args[1])
        let previewURL = args.count >= 3 ? URL(fileURLWithPath: args[2]) : nil
        try IconGeneratorMain.generateICNS(outputICNS: icnsURL, previewDir: previewURL)
    }
}
