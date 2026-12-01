// Draws one 1080×1920 frame of a how-to film: a step title and caption over a phone screenshot,
// with an optional crop and a green ring around what to tap.
//   swift film-frame.swift <spec.json> <out dir>
// spec.json: [{"image": "...png", "step": "1/3", "title": "...", "caption": "...",
//              "crop": [x, y, w, h], "ring": [x, y, w, h]}]   (crop and ring in screenshot pixels)
import AppKit
import CoreText
import Foundation

struct Frame: Decodable {
    let image: String
    let step: String?
    let title: String
    let caption: String
    let crop: [CGFloat]?
    let ring: [CGFloat]?
}

let args = CommandLine.arguments
let specURL = URL(fileURLWithPath: args[1])
let outDir = URL(fileURLWithPath: args[2])
let fontDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../Shared/Fonts")
for name in ["DMSans-Regular", "DMSans-Medium", "JetBrainsMono-Medium"] {
    CTFontManagerRegisterFontsForURL(fontDir.appendingPathComponent("\(name).ttf") as CFURL, .process, nil)
}
let frames = try JSONDecoder().decode([Frame].self, from: Data(contentsOf: specURL))
let base = specURL.deletingLastPathComponent()

let W: CGFloat = 1080, H: CGFloat = 1920
let green = NSColor(srgbRed: 0x30 / 255, green: 0xD1 / 255, blue: 0x58 / 255, alpha: 1)
let bg = NSColor(srgbRed: 0x0D / 255, green: 0x0D / 255, blue: 0x0D / 255, alpha: 1)

func font(_ name: String, _ size: CGFloat) -> NSFont { NSFont(name: name, size: size) ?? .systemFont(ofSize: size) }

@discardableResult
func draw(_ text: String, font f: NSFont, color: NSColor, in rect: CGRect) -> CGFloat {
    let style = NSMutableParagraphStyle()
    style.lineSpacing = f.pointSize * 0.18
    let s = NSAttributedString(string: text, attributes: [.font: f, .foregroundColor: color, .paragraphStyle: style])
    let size = s.boundingRect(with: CGSize(width: rect.width, height: 2000), options: [.usesLineFragmentOrigin]).size
    // Flipped context: y grows downwards.
    s.draw(with: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: size.height), options: [.usesLineFragmentOrigin])
    return size.height
}

for (i, f) in frames.enumerated() {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext
    cg.translateBy(x: 0, y: H); cg.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)

    bg.setFill(); CGRect(x: 0, y: 0, width: W, height: H).fill()
    // A soft green glow behind the text.
    let glow = NSGradient(colors: [green.withAlphaComponent(0.22), green.withAlphaComponent(0)])!
    glow.draw(fromCenter: CGPoint(x: W * 0.2, y: 120), radius: 0, toCenter: CGPoint(x: W * 0.2, y: 120), radius: 900, options: [])

    var y: CGFloat = 96
    let brand = "textfox" + (f.step.map { "  ·  step \($0)" } ?? "")
    y += draw(brand, font: font("JetBrainsMono-Medium", 30), color: green, in: CGRect(x: 80, y: y, width: 920, height: 60)) + 22
    y += draw(f.title, font: font("DMSans-Medium", 66), color: .white, in: CGRect(x: 80, y: y, width: 920, height: 300)) + 18
    y += draw(f.caption, font: font("DMSans-Regular", 38), color: NSColor(white: 0.72, alpha: 1), in: CGRect(x: 80, y: y, width: 920, height: 400))

    // The screenshot, cropped if asked, in a rounded frame filling the space below the text.
    let shot = NSImage(contentsOf: base.appendingPathComponent(f.image))!
    let src = shot.representations.first.map { CGSize(width: $0.pixelsWide, height: $0.pixelsHigh) } ?? shot.size
    let crop = f.crop.map { CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) } ?? CGRect(origin: .zero, size: src)
    let top = y + 60, bottom = H - 70
    let scale = min((bottom - top) / crop.height, 900 / crop.width)
    let size = CGSize(width: crop.width * scale, height: crop.height * scale)
    let dest = CGRect(x: (W - size.width) / 2, y: top + (bottom - top - size.height) / 2, width: size.width, height: size.height)
    let radius: CGFloat = f.crop == nil ? 56 : 36
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow(); shadow.shadowBlurRadius = 40; shadow.shadowColor = .black.withAlphaComponent(0.6)
    shadow.set()
    NSBezierPath(roundedRect: dest, xRadius: radius, yRadius: radius).fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: dest, xRadius: radius, yRadius: radius).addClip()
    // NSImage draws with a flipped source rect in a flipped context; crop from the top-left.
    let from = CGRect(x: crop.minX, y: src.height - crop.maxY, width: crop.width, height: crop.height)
    let pixelScale = shot.size.width / src.width
    shot.draw(in: dest, from: CGRect(x: from.minX * pixelScale, y: from.minY * pixelScale, width: from.width * pixelScale, height: from.height * pixelScale),
              operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    NSGraphicsContext.restoreGraphicsState()
    NSColor(white: 1, alpha: 0.16).setStroke()
    let border = NSBezierPath(roundedRect: dest, xRadius: radius, yRadius: radius); border.lineWidth = 3; border.stroke()

    if let r = f.ring {
        let ring = CGRect(x: dest.minX + (r[0] - crop.minX) * scale - 14, y: dest.minY + (r[1] - crop.minY) * scale - 14,
                          width: r[2] * scale + 28, height: r[3] * scale + 28)
        green.setStroke()
        let p = NSBezierPath(roundedRect: ring, xRadius: 28, yRadius: 28); p.lineWidth = 9; p.stroke()
    }

    NSGraphicsContext.current = nil
    let png = rep.representation(using: .png, properties: [:])!
    try png.write(to: outDir.appendingPathComponent(String(format: "%02d.png", i)))
}
print("\(frames.count) frames")
