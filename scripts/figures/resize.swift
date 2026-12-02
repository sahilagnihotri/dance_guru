// Shrinks a PNG so its longest side is at most N pixels. Used instead of sips, which writes a temporary
// file to the system temp folder that the Claude Code sandbox blocks.
// Usage: swift resize.swift IN.png OUT.png N
import Foundation
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
guard a.count == 4, let n = Int(a[3]),
      let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1]) as CFURL, nil) else {
    FileHandle.standardError.write("usage: resize.swift IN.png OUT.png N\n".data(using: .utf8)!); exit(2)
}
let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                             kCGImageSourceThumbnailMaxPixelSize: n,
                             kCGImageSourceCreateThumbnailWithTransform: true]
guard let img = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary),
      let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath: a[2]) as CFURL, UTType.png.identifier as CFString, 1, nil)
else { FileHandle.standardError.write("cannot read \(a[1])\n".data(using: .utf8)!); exit(1) }
CGImageDestinationAddImage(dst, img, nil)
guard CGImageDestinationFinalize(dst) else { FileHandle.standardError.write("cannot write \(a[2])\n".data(using: .utf8)!); exit(1) }
