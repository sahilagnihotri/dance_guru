import CoreGraphics
import DanceGuruStore
import Foundation
import ImageIO

/// The follower's dress, chosen in Settings (DG-67). Painted on her body, so each is a cut and a cloth.
enum Dress: String, CaseIterable, Identifiable, Sendable {
    /// The first dress: strapless, from the top of the chest to below the knee.
    case classic
    /// Red satin with thin straps, slit on her right side so her right thigh shows as she steps (DG-63, R8).
    case slit
    /// The slit dress with the back open to the waist.
    case openBack
    /// The slit cut in black velvet.
    case blackVelvet

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: "Classic"
        case .slit: "Slit"
        case .openBack: "Open back"
        case .blackVelvet: "Black velvet"
        }
    }

    /// The cut, as a bit of the outfit mask.
    var cut: UInt8 {
        switch self {
        case .classic: OutfitMask.classic
        case .slit, .blackVelvet: OutfitMask.slit
        case .openBack: OutfitMask.openBack
        }
    }

    /// Linear RGB.
    var colour: SIMD3<Double> {
        switch self {
        case .classic: SIMD3(0.45, 0.03, 0.05)
        case .slit, .openBack: SIMD3(0.50, 0.02, 0.04)
        case .blackVelvet: SIMD3(0.018, 0.016, 0.02)
        }
    }

    var roughness: Double {
        switch self {
        case .classic: 0.6
        case .slit, .openBack: 0.42
        case .blackVelvet: 0.95
        }
    }
}

/// The follower's shoes. Painted on her bare feet; a raised heel is DG-69.
enum Shoes: String, CaseIterable, Identifiable, Sendable {
    /// Open toe, with a T strap and an ankle strap; skin shows between the straps.
    case sandal
    /// Closed toe, cut low over the instep.
    case court

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sandal: "Tango sandal"
        case .court: "Court shoe"
        }
    }

    var cut: UInt8 { self == .sandal ? OutfitMask.sandal : OutfitMask.court }
    var colour: SIMD3<Double> { SIMD3(0.02, 0.02, 0.02) }
    var roughness: Double { self == .sandal ? 0.3 : 0.2 }
}

struct Outfit: Hashable, Sendable {
    var dress: Dress
    var shoes: Shoes

    static let standard = Outfit(dress: .slit, shoes: .sandal)

    /// The `UserDefaults` keys the choice was kept under before it moved into `UserSettings` (DG-75). Read
    /// once by `migrate`, then removed.
    static let legacyDressKey = "follower.dress", legacyShoesKey = "follower.shoes"

    init(dress: Dress, shoes: Shoes) {
        self.dress = dress
        self.shoes = shoes
    }

    /// The synced choice. An empty part (never chosen) or an unknown one (from a newer version, say) falls
    /// back to the standard.
    init(settings: UserSettings) {
        dress = Dress(rawValue: settings.followerDress) ?? Self.standard.dress
        shoes = Shoes(rawValue: settings.followerShoes) ?? Self.standard.shoes
    }

    func save(to settings: UserSettings) {
        settings.followerDress = dress.rawValue
        settings.followerShoes = shoes.rawValue
    }

    /// Moves a choice made before DG-75 out of `defaults` into `settings`, so a dancer keeps it. A part
    /// already set in `settings` (synced from another device, say) is kept, and an unknown old value is
    /// dropped. The old keys are removed either way, so this does its work once per device and is a no-op
    /// after. Returns true when it changed `settings`.
    @discardableResult
    static func migrate(from defaults: UserDefaults, into settings: UserSettings) -> Bool {
        var changed = false
        if settings.followerDress.isEmpty, let raw = defaults.string(forKey: legacyDressKey), Dress(rawValue: raw) != nil {
            settings.followerDress = raw
            changed = true
        }
        if settings.followerShoes.isEmpty, let raw = defaults.string(forKey: legacyShoesKey), Shoes(rawValue: raw) != nil {
            settings.followerShoes = raw
            changed = true
        }
        defaults.removeObject(forKey: legacyDressKey)
        defaults.removeObject(forKey: legacyShoesKey)
        return changed
    }

    /// For the couple view's accessibility value.
    var label: String { "\(dress.title), \(shoes.title)" }
}

/// The bits of `FollowerOutfits.png`, one grey byte per texel of her body texture. Written by
/// scripts/figures/paint_clothes.swift; keep the two in step.
enum OutfitMask {
    static let body: UInt8 = 1, classic: UInt8 = 2, slit: UInt8 = 4, openBack: UInt8 = 8
    static let sandal: UInt8 = 16, court: UInt8 = 32
}

/// Paints an outfit over the follower's bare body textures, with the recipe paint_clothes.swift uses for the
/// leader: the cloth's colour shaded by the skin's own brightness, mostly flat normals, an even roughness.
struct OutfitPainter: Sendable {
    /// The body textures inside HumanFollower.usdz.
    static let baseName = "T_Superhero_Female_Dark_BaseColor.png", normalName = "T_Superhero_Female_Normal.png",
               roughnessName = "T_Superhero_Female_Roughness.png"
    static let maskName = "FollowerOutfits", usdzName = "HumanFollower"

    let width: Int, height: Int
    /// RGBA, rows from the top.
    let base: [UInt8], normal: [UInt8], roughness: [UInt8]
    let mask: [UInt8]
    let meanLuma: Double

    struct Painted: @unchecked Sendable {
        let base: CGImage, normal: CGImage, roughness: CGImage
    }

    enum Failure: Error { case missing(String), size(String) }

    init(base: [UInt8], normal: [UInt8], roughness: [UInt8], mask: [UInt8], width: Int, height: Int) throws {
        guard base.count == width * height * 4, normal.count == base.count, roughness.count == base.count,
              mask.count == width * height else { throw Failure.size("textures and mask differ in size") }
        self.width = width
        self.height = height
        self.base = base
        self.normal = normal
        self.roughness = roughness
        self.mask = mask
        var sum = 0.0, n = 0
        for i in 0..<(width * height) where mask[i] & OutfitMask.body != 0 {
            sum += Self.luma(base, i)
            n += 1
        }
        meanLuma = max(1e-4, sum / Double(max(n, 1)))
    }

    /// Reads the bare textures out of the bundled usdz and the mask next to it.
    static func bundled(_ bundle: Bundle = .main) throws -> OutfitPainter {
        guard let usdz = bundle.url(forResource: usdzName, withExtension: "usdz")
        else { throw Failure.missing("HumanFollower.usdz") }
        guard let maskURL = bundle.url(forResource: maskName, withExtension: "png") else {
            throw Failure.missing("\(maskName).png")
        }
        let files = try StoredZip.files(Data(contentsOf: usdz, options: .mappedIfSafe))
        func rgba(_ name: String) throws -> (bytes: [UInt8], width: Int, height: Int) {
            guard let data = files[name] else { throw Failure.missing(name) }
            return try decode(data, grey: false)
        }
        let base = try rgba(baseName), normal = try rgba(normalName), roughness = try rgba(roughnessName)
        let mask = try decode(Data(contentsOf: maskURL), grey: true)
        guard mask.width == base.width, mask.height == base.height else {
            throw Failure.size("mask \(mask.width)x\(mask.height), texture \(base.width)x\(base.height)")
        }
        return try OutfitPainter(base: base.bytes, normal: normal.bytes, roughness: roughness.bytes, mask: mask.bytes,
                                 width: base.width, height: base.height)
    }

    /// Texels each cut covers, for tests and the log.
    func count(_ bit: UInt8) -> Int { mask.reduce(0) { $0 + ($1 & bit != 0 ? 1 : 0) } }

    /// The three body textures with `dress` and `shoes` painted on. Nil for either leaves that part bare.
    func paint(dress: Dress?, shoes: Shoes?) -> Painted {
        var base = self.base, normal = self.normal, roughness = self.roughness
        let toSRGB = Self.toSRGB, flat: [Double] = [128, 128, 255]
        let garments = [dress.map { ($0.cut, $0.colour, $0.roughness) }, shoes.map { ($0.cut, $0.colour, $0.roughness) }]
            .compactMap { $0 }
        for (cut, colour, r) in garments {
            let rough = UInt8((r * 255).rounded())
            for i in 0..<(width * height) where mask[i] & cut != 0 {
                let shade = 0.8 + 0.2 * min(1.4, Self.luma(self.base, i) / meanLuma)
                for c in 0..<3 {
                    let v = min(1, max(0, colour[c] * shade))
                    base[i * 4 + c] = toSRGB[Int((v * 4095).rounded())]
                    normal[i * 4 + c] = UInt8((Double(self.normal[i * 4 + c]) * 0.2 + flat[c] * 0.8).rounded())
                }
                base[i * 4 + 3] = 255
                // glTF puts roughness in green and metallic in blue. Red gets it too, so the value reads the
                // same whichever channel the renderer samples.
                roughness[i * 4] = rough
                roughness[i * 4 + 1] = rough
                roughness[i * 4 + 2] = 0
            }
        }
        return Painted(base: Self.image(base, width: width, height: height),
                       normal: Self.image(normal, width: width, height: height),
                       roughness: Self.image(roughness, width: width, height: height))
    }

    // MARK: Pixels

    static let toLinear: [Double] = (0..<256).map { v in
        let c = Double(v) / 255
        return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }
    /// Linear 0...1 in 4096 steps to an sRGB byte.
    static let toSRGB: [UInt8] = (0...4095).map { k in
        let c = Double(k) / 4095, s = c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1 / 2.4) - 0.055
        return UInt8((s * 255).rounded())
    }

    static func luma(_ rgba: [UInt8], _ i: Int) -> Double {
        0.2126 * toLinear[Int(rgba[i * 4])] + 0.7152 * toLinear[Int(rgba[i * 4 + 1])]
            + 0.0722 * toLinear[Int(rgba[i * 4 + 2])]
    }

    /// Decodes a PNG the way paint_clothes.swift does: drawn into an sRGB RGBA (or device grey) bitmap.
    static func decode(_ data: Data, grey: Bool) throws -> (bytes: [UInt8], width: Int, height: Int) {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { throw Failure.missing("an image") }
        let channels = grey ? 1 : 4
        var bytes = [UInt8](repeating: 0, count: img.width * img.height * channels)
        let drawn = bytes.withUnsafeMutableBytes { raw -> Bool in
            guard let ctx = CGContext(data: raw.baseAddress, width: img.width, height: img.height, bitsPerComponent: 8,
                                      bytesPerRow: img.width * channels,
                                      space: grey ? CGColorSpaceCreateDeviceGray() : CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: grey ? CGImageAlphaInfo.none.rawValue
                                          : CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .none
            ctx.draw(img, in: CGRect(x: 0, y: 0, width: img.width, height: img.height))
            return true
        }
        guard drawn else { throw Failure.missing("a bitmap context") }
        return (bytes, img.width, img.height)
    }

    static func image(_ rgba: [UInt8], width: Int, height: Int) -> CGImage {
        let provider = CGDataProvider(data: Data(rgba) as CFData)!
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                       space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }
}

/// The files of a zip whose entries are stored uncompressed, as a usdz's always are.
enum StoredZip {
    enum Failure: Error { case notAZip, compressed(String) }

    static func files(_ data: Data) throws -> [String: Data] {
        let bytes = [UInt8](data)
        func u16(_ at: Int) -> Int { Int(bytes[at]) | Int(bytes[at + 1]) << 8 }
        func u32(_ at: Int) -> Int { u16(at) | u16(at + 2) << 16 }
        // The end of central directory record: its signature, searched for from the end.
        guard bytes.count >= 22, let end = stride(from: bytes.count - 22, through: 0, by: -1)
            .first(where: { u32($0) == 0x0605_4B50 }) else { throw Failure.notAZip }
        var at = u32(end + 16), out: [String: Data] = [:]
        for _ in 0..<u16(end + 10) {
            guard at + 46 <= bytes.count, u32(at) == 0x0201_4B50 else { throw Failure.notAZip }
            let method = u16(at + 10), size = u32(at + 24), nameLength = u16(at + 28)
            let extra = u16(at + 30), comment = u16(at + 32), local = u32(at + 42)
            let name = String(decoding: bytes[(at + 46)..<(at + 46 + nameLength)], as: UTF8.self)
            guard method == 0 else { throw Failure.compressed(name) }
            guard local + 30 <= bytes.count, u32(local) == 0x0403_4B50 else { throw Failure.notAZip }
            let start = local + 30 + u16(local + 26) + u16(local + 28)
            guard start + size <= bytes.count else { throw Failure.notAZip }
            out[name] = data.subdata(in: (data.startIndex + start)..<(data.startIndex + start + size))
            at += 46 + nameLength + extra + comment
        }
        return out
    }
}
