// Draws the placeholder app icon: two footprints, left and right, on a deep red ground.
// Usage: scripts/release/make-icon.sh (compiles this and writes the asset catalog's AppIcon.png).
// Replace with a designed icon before the App Store; this exists so TestFlight accepts the build.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let size = 1024
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: rgb,
                          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { exit(1) }

let gradient = CGGradient(colorsSpace: rgb, colors: [CGColor(srgbRed: 0.55, green: 0.05, blue: 0.12, alpha: 1),
                                                     CGColor(srgbRed: 0.22, green: 0.02, blue: 0.08, alpha: 1)] as CFArray,
                          locations: [0, 1])!
ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: CGFloat(size)), end: .zero, options: [])

/// One footprint: a sole and a heel, turned a little outward.
func foot(at centre: CGPoint, turn degrees: CGFloat, colour: CGColor) {
    ctx.saveGState()
    ctx.translateBy(x: centre.x, y: centre.y)
    ctx.rotate(by: degrees * .pi / 180)
    ctx.setFillColor(colour)
    ctx.fillEllipse(in: CGRect(x: -85, y: -20, width: 170, height: 300))
    ctx.fillEllipse(in: CGRect(x: -65, y: -250, width: 130, height: 190))
    ctx.restoreGState()
}
foot(at: CGPoint(x: 400, y: 470), turn: 8, colour: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.95))
foot(at: CGPoint(x: 640, y: 560), turn: -8, colour: CGColor(srgbRed: 1, green: 0.78, blue: 0.45, alpha: 1))

guard let image = ctx.makeImage(),
      let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.png.identifier as CFString, 1, nil)
else { exit(1) }
CGImageDestinationAddImage(dest, image, nil)
guard CGImageDestinationFinalize(dest) else { exit(1) }
print("wrote \(out)")
