// Paints clothes into a character's body textures. The pack has no outfits, so the build gives each figure
// clothes by repainting the base colour, normal and roughness maps wherever cloth would cover the body.
//
// The characters stand in a T pose, so a point's bind pose position says what covers it: below the waist
// height trousers, below the ankle shoes, along the arm up to the wrist a sleeve. Each texel takes the
// position interpolated across its triangle, and the joint carrying most of the skin weight at its nearest
// corner, which keeps the head, neck and hands bare. Triangles are filled twice in UV space: first grown by
// a pixel so UV seams do not show a line of skin, then exactly, so the inside of every triangle is its own.
//
// Cloth keeps a little of the skin texture's shading, as fold and shadow detail, and a little of its normal
// map, so the body's form still reads through it; it is otherwise flat and matte. Shoes are glossy.
//
// The leader's clothes are painted here. The follower's are chosen in Settings (DG-67), so her textures stay
// bare and this writes an outfit mask instead: one grey byte per texel, whose bits say which dress cuts and
// which shoes cover it (`OutfitMask` below, read by the app's `OutfitPainter`). The app paints the chosen
// outfit over the bare textures with the same recipe as `repaint` here. The bare body texture has grey
// underwear; the band across her back is painted over with skin so an open back dress shows skin.
//
// Usage: swift paint_clothes.swift CHARACTER.gltf leader|follower TEXTURE_DIR [MASK.png]
//   Reads the body material's three textures by file name from TEXTURE_DIR and rewrites them in place. The
//   follower also needs MASK.png, where her outfit mask is written.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func fail(_ message: String) -> Never {
    FileHandle.standardError.write("paint_clothes: \(message)\n".data(using: .utf8)!)
    exit(1)
}

let args = CommandLine.arguments
guard (args.count == 4 && args[2] == "leader") || (args.count == 5 && args[2] == "follower") else {
    fail("usage: paint_clothes.swift CHARACTER.gltf leader|follower TEXTURE_DIR [MASK.png for the follower]")
}
let gltfURL = URL(fileURLWithPath: args[1]), role = args[2], textureDir = URL(fileURLWithPath: args[3])
let maskURL = args.count == 5 ? URL(fileURLWithPath: args[4]) : nil

// MARK: glTF

guard let gltf = try? JSONSerialization.jsonObject(with: Data(contentsOf: gltfURL)) as? [String: Any],
      let nodes = gltf["nodes"] as? [[String: Any]], let skins = gltf["skins"] as? [[String: Any]],
      let meshes = gltf["meshes"] as? [[String: Any]], let accessors = gltf["accessors"] as? [[String: Any]],
      let views = gltf["bufferViews"] as? [[String: Any]], let buffers = gltf["buffers"] as? [[String: Any]],
      let materials = gltf["materials"] as? [[String: Any]], let textures = gltf["textures"] as? [[String: Any]],
      let images = gltf["images"] as? [[String: Any]]
else { fail("\(gltfURL.path) is not a glTF with a skin") }

let bufferData: [Data] = buffers.map { b in
    guard let uri = b["uri"] as? String,
          let d = try? Data(contentsOf: gltfURL.deletingLastPathComponent().appendingPathComponent(uri))
    else { fail("buffer \(b) not readable") }
    return d
}

/// An accessor's values as Doubles, `components` per element.
func read(_ index: Int) -> (values: [Double], components: Int) {
    let a = accessors[index]
    guard let count = a["count"] as? Int, let type = a["type"] as? String, let kind = a["componentType"] as? Int,
          let viewIndex = a["bufferView"] as? Int else { fail("accessor \(index) incomplete") }
    let components = ["SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4][type] ?? 0
    let size = [5121: 1, 5123: 2, 5125: 4, 5126: 4][kind] ?? 0
    guard components > 0, size > 0 else { fail("accessor \(index): unsupported \(type) \(kind)") }
    let view = views[viewIndex]
    let data = bufferData[view["buffer"] as? Int ?? 0]
    let start = (view["byteOffset"] as? Int ?? 0) + (a["byteOffset"] as? Int ?? 0)
    let stride = (view["byteStride"] as? Int) ?? components * size
    var out = [Double]()
    out.reserveCapacity(count * components)
    data.withUnsafeBytes { raw in
        for i in 0..<count {
            for c in 0..<components {
                let at = start + i * stride + c * size
                switch kind {
                case 5121: out.append(Double(raw.load(fromByteOffset: at, as: UInt8.self)))
                case 5123: out.append(Double(raw.loadUnaligned(fromByteOffset: at, as: UInt16.self)))
                case 5125: out.append(Double(raw.loadUnaligned(fromByteOffset: at, as: UInt32.self)))
                default: out.append(Double(raw.loadUnaligned(fromByteOffset: at, as: Float.self)))
                }
            }
        }
    }
    return (out, components)
}

let jointNames: [String] = (skins[0]["joints"] as? [Int] ?? []).map { nodes[$0]["name"] as? String ?? "" }

// The body is the skinned mesh with the most vertices.
func vertexCount(_ mesh: [String: Any]) -> Int {
    guard let p = (mesh["primitives"] as? [[String: Any]])?.first, let attrs = p["attributes"] as? [String: Int],
          let pos = attrs["POSITION"] else { return 0 }
    return accessors[pos]["count"] as? Int ?? 0
}
guard let body = meshes.max(by: { vertexCount($0) < vertexCount($1) }),
      let primitive = (body["primitives"] as? [[String: Any]])?.first,
      let attrs = primitive["attributes"] as? [String: Int], let indexAccessor = primitive["indices"] as? Int,
      let materialIndex = primitive["material"] as? Int,
      let posA = attrs["POSITION"], let uvA = attrs["TEXCOORD_0"], let jA = attrs["JOINTS_0"], let wA = attrs["WEIGHTS_0"]
else { fail("no body mesh with positions, uvs and skin weights") }

let positions = read(posA).values, uvs = read(uvA).values, joints = read(jA).values, weights = read(wA).values
let indices = read(indexAccessor).values.map(Int.init)

// MARK: Outfit

enum Part: Int { case skin = 0, top, bottom, shoes }

struct Outfit {
    /// Linear RGB, 0...1.
    let colour: [Part: SIMD3<Double>]
    let roughness: [Part: Double]
    /// What covers a point, from its dominant joint and its bind pose position in metres: x to the dancer's
    /// left, y up, z forward.
    let part: (_ joint: String, _ x: Double, _ y: Double, _ z: Double) -> Part
}

func isArm(_ j: String) -> Bool { j.hasPrefix("upperarm") || j.hasPrefix("lowerarm") }
/// The head, neck, hands and fingers stay bare in both outfits.
func isBare(_ j: String) -> Bool {
    j == "Head" || j == "neck_01" || j.hasPrefix("hand")
        || ["index", "middle", "pinky", "ring", "thumb"].contains { j.hasPrefix($0) }
}

// Measured from the skins' bind poses: male pelvis 0.95, wrist 0.71 out; female pelvis 0.93, shoulder
// joint 0.15 out, knee 0.54, ankle 0.07 to 0.09.
// White shirt with long sleeves, charcoal trousers, black shoes.
let leaderOutfit = Outfit(colour: [.top: SIMD3(0.86, 0.86, 0.84), .bottom: SIMD3(0.07, 0.07, 0.08),
                                   .shoes: SIMD3(0.02, 0.02, 0.02)],
                          roughness: [.top: 0.8, .bottom: 0.75, .shoes: 0.3]) { joint, x, y, _ in
    if isBare(joint) || abs(x) > 0.68 { return .skin }
    if y < 0.11 { return .shoes }
    if y < 1.0, !isArm(joint) { return .bottom }
    return .top
}

/// The bits of the follower's outfit mask. Bit 0 marks a texel some triangle of the body covers. Keep in
/// step with `OutfitMask` in App/Sources/Figures/Outfit.swift.
enum OutfitMask {
    static let body: UInt8 = 1, classic: UInt8 = 2, slit: UInt8 = 4, openBack: UInt8 = 8
    static let sandal: UInt8 = 16, court: UInt8 = 32

    static func bits(_ joint: String, _ x: Double, _ y: Double, _ z: Double) -> UInt8 {
        var bits = body
        if isBare(joint) || isArm(joint) { return bits }
        if y < 0.12 {
            if Shoes.sandal(x: x, y: y, z: z) { bits |= sandal }
            if Shoes.court(x: x, y: y, z: z) { bits |= court }
            return bits
        }
        if Dress.classic(y: y) { bits |= classic }
        if Dress.slit(x: x, y: y, z: z) { bits |= slit }
        if Dress.openBack(x: x, y: y, z: z) { bits |= openBack }
        return bits
    }
}

/// The follower's dresses, as heights in her bind pose (pelvis 0.93, knee 0.54, shoulder 1.45).
enum Dress {
    /// The first dress (86bd5c1): sleeveless, strapless, from just below the knee to the top of the
    /// underwear painted on the chest.
    static func classic(y: Double) -> Bool { y > 0.42 && y < 1.36 }

    // The slit dress (DG-63): thin straps and a shallow sweetheart neck. The skirt falls below the knee on
    // her left leg and is cut away on her right, the open side of the embrace: the hem climbs from the inside
    // of the right knee to the top of the thigh on the outside, so the leg shows as she steps.
    static let hem = 0.40, slitTop = 0.84, slitInner = 0.0, slitOuter = 0.07
    // The body texture has grey underwear painted up to 1.36 on the chest and round the back, so the dress
    // never dips below that in front.
    static let backTop = 1.36, neckCentre = 1.36, neckSlope = 0.7, bodiceTop = 1.42
    static let strapInner = 0.075, strapOuter = 0.115, strapTop = 1.52

    static func slit(x: Double, y: Double, z: Double) -> Bool {
        if y < 1.0 {
            guard x < 0 else { return y > hem }
            // Her right leg: the hem rises smoothly from the inside of the leg to the outside.
            let t = min(1, max(0, (-x - slitInner) / (slitOuter - slitInner)))
            return y > hem + (slitTop - hem) * t * t * (3 - 2 * t)
        }
        if abs(x) > strapInner, abs(x) < strapOuter, y < strapTop { return true }
        if z < 0 { return y < backTop }
        return y < min(bodiceTop, neckCentre + neckSlope * abs(x))
    }

    /// The slit dress with the back open down to the waist, where his right hand rests; the straps stay.
    /// The opening is the back proper (the spine lies 0.06 to 0.14 behind the joints' plane), not the sides.
    static let backOpening = -0.04, backLow = 1.04
    static func openBack(x: Double, y: Double, z: Double) -> Bool {
        guard slit(x: x, y: y, z: z) else { return false }
        if y > backLow, z < backOpening { return abs(x) > strapInner && abs(x) < strapOuter }
        return true
    }
}

/// Her shoes, painted on the foot. Measured: the sole is at 0, the heel at z -0.13, the toes at +0.13, the
/// instep's middle 0.121 out from the centre line and 0.06 high, the ankle 0.07 to 0.09 high behind z -0.02.
enum Shoes {
    static let footCentre = 0.121

    /// An open toe tango sandal: a thin sole edge, a heel cup, an ankle strap, a strap over the base of the
    /// toes and a T strap up the instep joining the two. Skin shows between the straps and at the toes.
    static func sandal(x: Double, y: Double, z: Double) -> Bool {
        let across = abs(x) - footCentre
        if y < 0.012 { return true }
        if z < -0.085, y < 0.07 { return true }
        if y > 0.062, y < 0.088, z < -0.01 { return true }
        if z > 0.05, z < 0.075 { return true }
        return abs(across) < 0.012 && z > -0.03 && z <= 0.05 && y > 0.03
    }

    /// A closed court shoe: the whole foot to just under the instep, with a heel counter up the back.
    static func court(x: Double, y: Double, z: Double) -> Bool {
        y < 0.045 || (z < -0.05 && y < 0.08) || z > 0.03
    }
}

func dominantJoint(_ v: Int) -> String {
    var best = 0
    for k in 1..<4 where weights[v * 4 + k] > weights[v * 4 + best] { best = k }
    return jointNames[Int(joints[v * 4 + best])]
}
let vertexJoints = (0..<(positions.count / 3)).map(dominantJoint)

// MARK: Textures

func image(_ textureRef: Any?) -> URL {
    guard let ref = textureRef as? [String: Any], let t = ref["index"] as? Int,
          let source = textures[t]["source"] as? Int, let uri = images[source]["uri"] as? String
    else { fail("body material is missing a texture") }
    return textureDir.appendingPathComponent(uri)
}
let material = materials[materialIndex]
let pbr = material["pbrMetallicRoughness"] as? [String: Any] ?? [:]
let baseURL = image(pbr["baseColorTexture"]), normalURL = image(material["normalTexture"])
let roughURL = image(pbr["metallicRoughnessTexture"])

struct Pixels {
    let width: Int, height: Int
    var rgba: [UInt8]
}

func load(_ url: URL) -> Pixels {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil)
    else { fail("cannot read \(url.path)") }
    var px = Pixels(width: img.width, height: img.height, rgba: [UInt8](repeating: 0, count: img.width * img.height * 4))
    px.rgba.withUnsafeMutableBytes { raw in
        let ctx = CGContext(data: raw.baseAddress, width: img.width, height: img.height, bitsPerComponent: 8,
                            bytesPerRow: img.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: img.width, height: img.height))
    }
    return px
}

func save(_ px: Pixels, _ url: URL) {
    var bytes = px.rgba
    let made: CGImage? = bytes.withUnsafeMutableBytes { raw in
        CGContext(data: raw.baseAddress, width: px.width, height: px.height, bitsPerComponent: 8,
                  bytesPerRow: px.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.makeImage()
    }
    guard let img = made,
          let dst = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { fail("cannot write \(url.path)") }
    CGImageDestinationAddImage(dst, img, nil)
    guard CGImageDestinationFinalize(dst) else { fail("cannot write \(url.path)") }
}

/// One byte per pixel, as an 8 bit grey PNG with no colour conversion.
func saveGrey(_ bytes: [UInt8], width: Int, height: Int, _ url: URL) {
    var copy = bytes
    let made: CGImage? = copy.withUnsafeMutableBytes { raw in
        CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)?.makeImage()
    }
    guard let img = made,
          let dst = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { fail("cannot write \(url.path)") }
    CGImageDestinationAddImage(dst, img, nil)
    guard CGImageDestinationFinalize(dst) else { fail("cannot write \(url.path)") }
}

var base = load(baseURL), normal = load(normalURL), rough = load(roughURL)
guard normal.width == base.width, rough.width == base.width, normal.height == base.height, rough.height == base.height
else { fail("body textures differ in size") }
let width = base.width, height = base.height

// MARK: Rasterize the parts in UV space

/// 0 where no triangle lands. The leader's texels hold 1 plus the Part's raw value; the follower's hold the
/// bits of her outfit mask.
var mask = [UInt8](repeating: 0, count: width * height)
/// The follower's back above the waist, where an open back dress shows skin.
var upperBack = [Bool](repeating: false, count: width * height)

func distance(_ q: SIMD2<Double>, toSegment s: SIMD2<Double>, _ t: SIMD2<Double>) -> Double {
    let e = t - s, len2 = max((e * e).sum(), 1e-12)
    let k = min(1, max(0, ((q - s) * e).sum() / len2))
    let d = q - (s + e * k)
    return (d * d).sum().squareRoot()
}

/// Paints the part each texel of triangle a, b, c wears, including texels up to `grow` pixels outside it.
func fill(_ a: Int, _ b: Int, _ c: Int, grow: Double) {
    let corners = [a, b, c]
    // glTF UVs put v = 0 at the top of the image, the same as pixel rows.
    let p = corners.map { SIMD2(uvs[$0 * 2] * Double(width), uvs[$0 * 2 + 1] * Double(height)) }
    let area = (p[1].x - p[0].x) * (p[2].y - p[0].y) - (p[2].x - p[0].x) * (p[1].y - p[0].y)
    guard abs(area) > 1e-9 else { return }
    let x0 = max(0, Int(floor(min(p[0].x, p[1].x, p[2].x) - grow))), x1 = min(width - 1, Int(ceil(max(p[0].x, p[1].x, p[2].x) + grow)))
    let y0 = max(0, Int(floor(min(p[0].y, p[1].y, p[2].y) - grow))), y1 = min(height - 1, Int(ceil(max(p[0].y, p[1].y, p[2].y) + grow)))
    guard x0 <= x1, y0 <= y1 else { return }
    for py in y0...y1 {
        for px in x0...x1 {
            let q = SIMD2(Double(px) + 0.5, Double(py) + 0.5)
            // Barycentric weights; all non-negative inside the triangle.
            var w = [0.0, 0.0, 0.0]
            for i in 0..<3 {
                let s = p[(i + 1) % 3], t = p[(i + 2) % 3]
                w[i] = ((t.x - s.x) * (q.y - s.y) - (t.y - s.y) * (q.x - s.x)) / area
            }
            if w.contains(where: { $0 < 0 }) {
                guard grow > 0, (0..<3).map({ distance(q, toSegment: p[$0], p[($0 + 1) % 3]) }).min()! <= grow else { continue }
                // Just outside: take the nearest point's values by clamping onto the triangle.
                w = w.map { max(0, $0) }
                let total = w.reduce(0, +)
                w = w.map { $0 / max(total, 1e-12) }
            }
            var x = 0.0, y = 0.0, z = 0.0
            for i in 0..<3 {
                x += w[i] * positions[corners[i] * 3]
                y += w[i] * positions[corners[i] * 3 + 1]
                z += w[i] * positions[corners[i] * 3 + 2]
            }
            let nearest = (0..<3).max { w[$0] < w[$1] }!
            let joint = vertexJoints[corners[nearest]]
            if role == "leader" {
                mask[py * width + px] = UInt8(1 + leaderOutfit.part(joint, x, y, z).rawValue)
            } else {
                mask[py * width + px] = OutfitMask.bits(joint, x, y, z)
                upperBack[py * width + px] = !isArm(joint) && !isBare(joint) && z < Dress.backOpening
                    && y > Dress.backLow && y < 1.45
            }
        }
    }
}

for grow in [1.0, 0.0] {
    for t in stride(from: 0, to: indices.count, by: 3) { fill(indices[t], indices[t + 1], indices[t + 2], grow: grow) }
}

// MARK: Repaint

/// sRGB byte to linear and back.
func linear(_ v: UInt8) -> Double { let c = Double(v) / 255; return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
func srgb(_ v: Double) -> UInt8 {
    let c = min(1, max(0, v)), s = c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1 / 2.4) - 0.055
    return UInt8((s * 255).rounded())
}

/// The cloth recipe, shared with the app's `OutfitPainter`: the colour shaded by the skin's own brightness,
/// mostly flat normals and an even roughness.
func repaint(_ i: Int, colour: SIMD3<Double>, roughness r: Double, meanLuma: Double) {
    let luma = 0.2126 * linear(base.rgba[i * 4]) + 0.7152 * linear(base.rgba[i * 4 + 1]) + 0.0722 * linear(base.rgba[i * 4 + 2])
    let shade = 0.8 + 0.2 * min(1.4, luma / meanLuma)
    for c in 0..<3 { base.rgba[i * 4 + c] = srgb(colour[c] * shade) }
    base.rgba[i * 4 + 3] = 255
    // Mostly flat normals: cloth hides the muscle detail but keeps a hint of the form.
    let flat: [Double] = [128, 128, 255]
    for c in 0..<3 { normal.rgba[i * 4 + c] = UInt8((Double(normal.rgba[i * 4 + c]) * 0.2 + flat[c] * 0.8).rounded()) }
    // glTF metallic roughness: roughness in green, metallic in blue.
    rough.rgba[i * 4 + 1] = UInt8((r * 255).rounded())
    rough.rgba[i * 4 + 2] = 0
}

// The skin's mean brightness, so cloth shading is relative to it.
var sum = 0.0, n = 0
for i in 0..<(width * height) where mask[i] > 0 {
    sum += 0.2126 * linear(base.rgba[i * 4]) + 0.7152 * linear(base.rgba[i * 4 + 1]) + 0.0722 * linear(base.rgba[i * 4 + 2])
    n += 1
}
let meanLuma = max(1e-4, sum / Double(max(n, 1)))
let total = Double(width * height)

if role == "leader" {
    var counts = [Part: Int]()
    for i in 0..<(width * height) {
        guard mask[i] > 1, let part = Part(rawValue: Int(mask[i]) - 1), let colour = leaderOutfit.colour[part],
              let r = leaderOutfit.roughness[part] else { continue }
        counts[part, default: 0] += 1
        repaint(i, colour: colour, roughness: r, meanLuma: meanLuma)
    }
    save(base, baseURL)
    save(normal, normalURL)
    save(rough, roughURL)
    print("\(role): painted " + [Part.top, .bottom, .shoes].map { p in
        "\(p) \(String(format: "%.1f", Double(counts[p, default: 0]) / total * 100))%"
    }.joined(separator: ", ") + " of \(width)x\(height)")
} else {
    // The underwear band across her back: grey, where skin is orange. Painted over with the back's own mean
    // skin colour, kept a little darker or lighter by the band's own shading.
    func isGrey(_ i: Int) -> Bool {
        let r = Int(base.rgba[i * 4]), g = Int(base.rgba[i * 4 + 1]), b = Int(base.rgba[i * 4 + 2])
        return r - b < 30 && abs(r - g) < 20 && r < 140
    }
    var skin = SIMD3<Double>(0, 0, 0), skinCount = 0.0, greyLuma = 0.0, greys = [Int]()
    for i in 0..<(width * height) where upperBack[i] {
        if isGrey(i) {
            greys.append(i)
            greyLuma += Double(base.rgba[i * 4 + 1])
        } else {
            for c in 0..<3 { skin[c] += linear(base.rgba[i * 4 + c]) }
            skinCount += 1
        }
    }
    guard skinCount > 0 else { fail("no skin found on her back") }
    skin /= skinCount
    let meanGrey = greyLuma / Double(max(greys.count, 1))
    for i in greys {
        let shade = 0.9 + 0.1 * Double(base.rgba[i * 4 + 1]) / max(meanGrey, 1)
        for c in 0..<3 { base.rgba[i * 4 + c] = srgb(skin[c] * shade) }
    }
    save(base, baseURL)
    guard let maskURL else { fail("the follower needs a mask path") }
    saveGrey(mask, width: width, height: height, maskURL)
    var line = "follower: bare textures, \(greys.count) underwear texels on her back painted as skin; mask"
    for (name, bit) in [("classic", OutfitMask.classic), ("slit", OutfitMask.slit), ("open back", OutfitMask.openBack),
                        ("sandal", OutfitMask.sandal), ("court", OutfitMask.court)] {
        let share = Double(mask.filter { $0 & bit != 0 }.count) / total * 100
        line += " \(name) \(String(format: "%.1f", share))%"
    }
    print(line)
}
