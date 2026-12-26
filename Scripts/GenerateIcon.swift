import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Original artwork using geometric paths and system graphics APIs.
let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}
func gradient(in context: CGContext, rect: CGRect, radius: CGFloat, top: CGColor, bottom: CGColor) {
    context.saveGState()
    context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    context.clip()
    let fill = CGGradient(colorsSpace: rgb, colors: [top, bottom] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(fill, start: CGPoint(x: rect.midX, y: rect.maxY),
                               end: CGPoint(x: rect.midX, y: rect.minY), options: [])
    context.restoreGState()
}
func icon(_ size: Int) -> CGImage {
    let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                            space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale = CGFloat(size) / 1024
    context.scaleBy(x: scale, y: scale)

    let tile = CGRect(x: 103, y: 112, width: 818, height: 818)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -22), blur: 29, color: color(0.03, 0.14, 0.20, 0.31))
    context.setFillColor(color(0.075, 0.35, 0.42))
    context.addPath(CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil))
    context.fillPath()
    context.restoreGState()
    gradient(in: context, rect: tile, radius: 185, top: color(0.14, 0.65, 0.65), bottom: color(0.05, 0.28, 0.38))

    let cap = CGRect(x: 200, y: 330, width: 624, height: 397)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -23), blur: 25, color: color(0.01, 0.15, 0.21, 0.36))
    context.setFillColor(color(0.73, 0.91, 0.91))
    context.addPath(CGPath(roundedRect: cap, cornerWidth: 93, cornerHeight: 93, transform: nil))
    context.fillPath()
    context.restoreGState()
    gradient(in: context, rect: cap, radius: 93, top: color(1, 1, 1), bottom: color(0.80, 0.94, 0.92))
    context.setStrokeColor(color(0.045, 0.31, 0.38))
    context.setLineWidth(30)
    context.setLineCap(.round)
    context.setLineJoin(.round)

    func stroke(_ coordinates: [(CGFloat, CGFloat)], closed: Bool = false) {
        context.beginPath()
        context.addLines(between: coordinates.map { CGPoint(x: $0.0, y: $0.1) })
        if closed { context.closePath() }
        context.strokePath()
    }
    stroke([(281, 518), (390, 621), (499, 518), (450, 518),
            (450, 440), (330, 440), (330, 518)], closed: true)
    stroke([(552, 442), (640, 613), (730, 442)])
    stroke([(579, 497), (704, 497)])
    return context.makeImage()!
}
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 1 ? "" : "@2x"
        let file = output.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
        let image = CGImageDestinationCreateWithURL(file as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(image, icon(points * scale), nil)
        guard CGImageDestinationFinalize(image) else { exit(1) }
    }
}
