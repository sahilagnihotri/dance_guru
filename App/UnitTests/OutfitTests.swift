import DanceGuruStore
import Foundation
import SwiftData
import SwiftUI
import Testing
import UIKit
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

    /// DG-75: what the Settings pickers write (through `Outfit.save(to:)` on the synced settings) is what the
    /// couple view reads (`Outfit(settings:)`), across a save and a fresh context, as a later launch or a
    /// synced device would read it.
    @Test func settingsRoundTrip() throws {
        let container = try DanceGuruSchema.container(storage: .inMemory)
        let settings = try SettingsStore.current(in: container.mainContext)
        #expect(Outfit(settings: settings) == .standard, "nothing chosen reads as the standard outfit")
        for d in Dress.allCases {
            for s in Shoes.allCases {
                Outfit(dress: d, shoes: s).save(to: settings)
                try container.mainContext.save()
                let reread = try SettingsStore.current(in: ModelContext(container))
                #expect(Outfit(settings: reread) == Outfit(dress: d, shoes: s))
            }
        }
        settings.followerDress = "ballgown"
        settings.followerShoes = "boots"
        #expect(Outfit(settings: settings) == .standard, "an unknown value falls back")
    }

    /// DG-75: a choice kept in user defaults by an older version moves into the settings once, and the old
    /// keys are gone after, so a later change in Settings is not undone by a second migration.
    @Test func migratesTheOldDefaultsChoiceOnce() throws {
        let defaults = try freshDefaults()
        defaults.set(Dress.blackVelvet.rawValue, forKey: Outfit.legacyDressKey)
        defaults.set(Shoes.court.rawValue, forKey: Outfit.legacyShoesKey)
        let container = try DanceGuruSchema.container(storage: .inMemory)
        let settings = try SettingsStore.current(in: container.mainContext)

        #expect(Outfit.migrate(from: defaults, into: settings))
        #expect(Outfit(settings: settings) == Outfit(dress: .blackVelvet, shoes: .court), "the dancer keeps the choice")
        #expect(defaults.string(forKey: Outfit.legacyDressKey) == nil && defaults.string(forKey: Outfit.legacyShoesKey) == nil)

        Outfit(dress: .classic, shoes: .sandal).save(to: settings)
        #expect(!Outfit.migrate(from: defaults, into: settings), "a second run changes nothing")
        #expect(Outfit(settings: settings) == Outfit(dress: .classic, shoes: .sandal))
    }

    /// DG-75 call site: the root view runs the migration once on launch, before Settings or the couple view
    /// is ever shown (here the first launch role choice is on screen).
    @Test func theRootMigratesTheOldChoiceOnLaunch() async throws {
        let defaults = try freshDefaults()
        defaults.set(Dress.blackVelvet.rawValue, forKey: Outfit.legacyDressKey)
        defaults.set(Shoes.court.rawValue, forKey: Outfit.legacyShoesKey)
        let container = try DanceGuruSchema.container(storage: .inMemory)
        let settings = try SettingsStore.current(in: container.mainContext)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: RootView(legacyDefaults: defaults).modelContainer(container))
        window.makeKeyAndVisible()
        defer { window.isHidden = true; window.rootViewController = nil }

        for _ in 0..<30 where Outfit(settings: settings) == .standard {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(Outfit(settings: settings) == Outfit(dress: .blackVelvet, shoes: .court), "the dancer keeps the choice")
        #expect(defaults.string(forKey: Outfit.legacyDressKey) == nil && defaults.string(forKey: Outfit.legacyShoesKey) == nil)
    }

    /// A part already in the synced settings (chosen on another device) wins over this device's old value,
    /// an unknown old value is dropped, and nothing stored migrates as nothing.
    @Test func migrationKeepsASyncedChoiceAndDropsUnknownValues() throws {
        let container = try DanceGuruSchema.container(storage: .inMemory)
        let settings = try SettingsStore.current(in: container.mainContext)
        let empty = try freshDefaults()
        #expect(!Outfit.migrate(from: empty, into: settings))
        #expect(settings.followerDress.isEmpty && settings.followerShoes.isEmpty)

        let defaults = try freshDefaults()
        settings.followerDress = Dress.openBack.rawValue
        defaults.set(Dress.classic.rawValue, forKey: Outfit.legacyDressKey)
        defaults.set("boots", forKey: Outfit.legacyShoesKey)
        #expect(!Outfit.migrate(from: defaults, into: settings))
        #expect(settings.followerDress == Dress.openBack.rawValue && settings.followerShoes.isEmpty)
        #expect(defaults.string(forKey: Outfit.legacyDressKey) == nil && defaults.string(forKey: Outfit.legacyShoesKey) == nil)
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
