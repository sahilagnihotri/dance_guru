import Foundation
import SwiftUI
import Testing
@testable import DanceGuru

/// DG-67: the follower's outfit, stored by Settings and painted from the bundled mask.
@MainActor
struct OutfitTests {
    /// A defaults suite of its own, emptied first, so the test neither reads nor leaves the app's choice.
    func freshDefaults() throws -> UserDefaults {
        let name = "OutfitTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    /// What the Settings pickers write (through `@AppStorage` with the same keys) is what the couple view
    /// reads, and the other way round.
    @Test func settingsRoundTrip() throws {
        let defaults = try freshDefaults()
        #expect(Outfit(defaults: defaults) == .standard, "nothing stored reads as the standard outfit")

        let dress = AppStorage(wrappedValue: Outfit.standard.dress, Outfit.dressKey, store: defaults)
        let shoes = AppStorage(wrappedValue: Outfit.standard.shoes, Outfit.shoesKey, store: defaults)
        for d in Dress.allCases {
            for s in Shoes.allCases {
                dress.wrappedValue = d
                shoes.wrappedValue = s
                #expect(Outfit(defaults: defaults) == Outfit(dress: d, shoes: s))
            }
        }
        Outfit(dress: .classic, shoes: .court).save(to: defaults)
        // A fresh AppStorage, as a Settings screen opened later would make, reads what was saved.
        #expect(AppStorage(wrappedValue: Dress.slit, Outfit.dressKey, store: defaults).wrappedValue == .classic)
        #expect(AppStorage(wrappedValue: Shoes.sandal, Outfit.shoesKey, store: defaults).wrappedValue == .court)

        defaults.set("ballgown", forKey: Outfit.dressKey)
        defaults.set("boots", forKey: Outfit.shoesKey)
        #expect(Outfit(defaults: defaults) == .standard, "an unknown value falls back")
    }

    /// The bundled mask has every cut, and the cuts nest as designed: the classic dress covers the most,
    /// the slit takes her right thigh off it but adds straps, the open back takes her back off the slit.
    @Test func bundledMaskHasEveryCut() throws {
        let painter = try OutfitPainter.bundled()
        let body = painter.count(OutfitMask.body)
        let counts = [("classic", OutfitMask.classic), ("slit", OutfitMask.slit), ("open back", OutfitMask.openBack),
                      ("sandal", OutfitMask.sandal), ("court", OutfitMask.court)]
            .map { ($0.0, painter.count($0.1)) }
        print("OUTFIT mask \(painter.width)x\(painter.height), body \(body), \(counts)")
        let n = Dictionary(uniqueKeysWithValues: counts)
        #expect(body > painter.width * painter.height / 2)
        for (name, count) in counts { #expect(count > 1000, "\(name) is in the mask") }
        #expect(n["open back"]! < n["slit"]!)
        #expect(n["sandal"]! < n["court"]!)
        // The open back is the slit with less: no texel is in the open back and not the slit.
        let stray = zip(painter.mask.indices, painter.mask).filter { $1 & OutfitMask.openBack != 0 && $1 & OutfitMask.slit == 0 }
        #expect(stray.isEmpty)
    }

    /// Painting changes exactly the texels the cut covers, and nothing when the outfit is bare.
    @Test func paintTouchesOnlyTheCut() throws {
        let painter = try OutfitPainter.bundled()
        let bare = pixels(painter.paint(dress: nil, shoes: nil).base)
        #expect(bare == painter.base, "nothing painted leaves the bare texture as it was")
        for dress in Dress.allCases {
            let painted = pixels(painter.paint(dress: dress, shoes: nil).base)
            var outside = 0, inside = 0
            for i in 0..<(painter.width * painter.height) {
                let changed = (0..<3).contains { painted[i * 4 + $0] != bare[i * 4 + $0] }
                if painter.mask[i] & dress.cut != 0 { inside += changed ? 1 : 0 } else { outside += changed ? 1 : 0 }
            }
            print("OUTFIT paint \(dress.rawValue): changed \(inside) inside the cut, \(outside) outside")
            #expect(outside == 0, "\(dress.title) paints only its cut")
            #expect(inside > painter.count(dress.cut) / 2, "\(dress.title) paints its cut")
        }
    }

    func pixels(_ image: CGImage) -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let ctx = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                            bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return bytes
    }
}
