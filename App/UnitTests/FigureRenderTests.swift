import CoreGraphics
import Foundation
import ImageIO
import Metal
import RealityKit
import Testing
import UniformTypeIdentifiers
import DanceGuruKit
@testable import DanceGuru

/// Renders the couple offscreen and writes PNGs, so the figures can be looked at without running the app.
/// Each image must show the figures (not just the floor and background).
@MainActor
struct FigureRenderTests {
    static let folder = FileManager.default.temporaryDirectory.appendingPathComponent("figure-renders")

    func render(_ scene: CoupleScene, size: Int = 512) throws -> CGImage {
        let device = try #require(MTLCreateSystemDefaultDevice())
        let renderer = try RealityRenderer()
        renderer.entities.append(scene.root)
        renderer.activeCamera = scene.camera
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm_srgb, width: size, height: size,
                                                            mipmapped: false)
        desc.usage = [.renderTarget, .shaderRead]
        desc.storageMode = .shared
        let texture = try #require(device.makeTexture(descriptor: desc))
        let output = try RealityRenderer.CameraOutput(.singleProjection(colorTexture: texture))
        let done = Finished()
        try renderer.updateAndRender(deltaTime: 0.1, cameraOutput: output, onComplete: { _ in done.set() })
        let deadline = Date().addingTimeInterval(10)
        while !done.value && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
        #expect(done.value, "render finished")
        var bytes = [UInt8](repeating: 0, count: size * size * 4)
        texture.getBytes(&bytes, bytesPerRow: size * 4, from: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0)
        let context = try #require(CGContext(data: &bytes, width: size, height: size, bitsPerComponent: 8,
                                             bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                             bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                                                 | CGBitmapInfo.byteOrder32Little.rawValue))
        return try #require(context.makeImage())
    }

    func save(_ image: CGImage, _ name: String) throws {
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        let url = Self.folder.appendingPathComponent("\(name).png")
        let dest = try #require(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(dest, image, nil)
        #expect(CGImageDestinationFinalize(dest))
        print("FIGURE-RENDER \(url.path)")
    }

    /// Distinct colours in the middle of the image: a frame with no figures in it is floor and background only.
    func colours(_ image: CGImage) -> Int {
        let w = image.width, h = image.height
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        var seen = Set<Int>()
        for y in stride(from: h / 4, to: 3 * h / 4, by: 4) {
            for x in stride(from: w / 4, to: 3 * w / 4, by: 4) {
                let i = (y * w + x) * 4
                seen.insert(Int(bytes[i] >> 4) << 8 | Int(bytes[i + 1] >> 4) << 4 | Int(bytes[i + 2] >> 4))
            }
        }
        return seen.count
    }

    @Test(arguments: [(0.0, "front"), (90.0, "side"), (180.0, "back"), (270.0, "otherside")])
    func renderBasic8(degrees: Double, name: String) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        #expect(scene.leader is HumanFigure)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.basic8" })
        scene.update(sequence: .single(step), beat: 0, me: .leader, camera: .orbit, orbitDegrees: degrees)
        let image = try render(scene)
        try save(image, "basic8-\(name)")
        #expect(colours(image) > 20, "the figures are in the picture")
    }

    /// Mid stride in the walk, where the partners' knees used to meet (DG-42). Saved for a person to look at.
    @Test(arguments: [(90.0, "side"), (45.0, "quarter")])
    func renderWalkStride(degrees: Double, name: String) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.walk" })
        scene.update(sequence: .single(step), beat: 5.95, me: .leader, camera: .orbit, orbitDegrees: degrees)
        let image = try render(scene)
        try save(image, "walk-stride-\(name)")
        #expect(colours(image) > 20, "the figures are in the picture")
    }

    /// The follower alone, mid stride, from all round: her dress and the cut away hem on her right leg (DG-63).
    /// Saved for a person to look at.
    @Test(arguments: [0.0, 60.0, 120.0, 180.0, 240.0, 300.0])
    func renderFollowerDress(degrees: Double) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.walk" })
        scene.update(sequence: .single(step), beat: 5.95, me: .leader, camera: .orbit, orbitDegrees: degrees)
        scene.leader.root.isEnabled = false
        let image = try render(scene, size: 768)
        try save(image, "dress-\(Int(degrees))")
        #expect(colours(image) > 20, "the follower is in the picture")
    }

    /// Pixels where `figure` shows: the scene rendered with and without it, compared channel by channel.
    func pixels(of figure: any DancerFigure, in scene: CoupleScene) throws -> Int {
        let with = try rgba(render(scene))
        figure.root.isEnabled = false
        defer { figure.root.isEnabled = true }
        let without = try rgba(render(scene))
        var count = 0
        for i in stride(from: 0, to: with.count, by: 4)
        where (0..<3).contains(where: { abs(Int(with[i + $0]) - Int(without[i + $0])) > 24 }) { count += 1 }
        return count
    }

    func rgba(_ image: CGImage) -> [UInt8] {
        let w = image.width, h = image.height
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return bytes
    }

    /// Each embrace lesson from three views, for a visual check of the distance and the arms: from behind the
    /// leader's right shoulder (the closed side, her left arm over his right), from the side, and from behind
    /// his left shoulder (the joined hands). Straight behind the leader hides the follower, so every view must
    /// show a fair part of both figures (each is about 7000 to 13000 pixels at 512 square when in view).
    @Test(arguments: ["close", "open", "v"])
    func renderEmbraceLessons(embrace: String) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        #expect(scene.leader is HumanFigure)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.lesson.embrace.\(embrace)" })
        // The arms reach the hold at the end of the first movement (DG-46).
        let held = try #require(step.movements.first).endBeat
        for (degrees, view) in Self.lessonViews {
            scene.update(sequence: .single(step), beat: held, me: .leader, camera: .orbit, orbitDegrees: degrees)
            let image = try render(scene)
            try save(image, "lesson-\(embrace)-\(view)")
            #expect(colours(image) > 20, "the figures are in the picture")
            for (role, figure) in [("leader", scene.leader), ("follower", scene.follower)] {
                let shown = try pixels(of: figure, in: scene)
                print("LESSON-VIEW \(embrace) \(view) \(role) \(shown) pixels")
                #expect(shown > 4000, "the \(role) is hidden in the \(view) view of \(step.id): \(shown) pixels")
            }
        }
    }

    /// An embrace lesson at its first beat and halfway through the first movement, arms down and then on the
    /// way into the hold (DG-46). Saved for a person to look at.
    @Test(arguments: [(0.0, "start"), (0.5, "rising")])
    func renderArmsRising(fraction: Double, name: String) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.lesson.embrace.close" })
        let beat = fraction * (try #require(step.movements.first).endBeat)
        scene.update(sequence: .single(step), beat: beat, me: .leader, camera: .orbit, orbitDegrees: 90)
        let image = try render(scene)
        try save(image, "lesson-close-\(name)")
        #expect(colours(image) > 20, "the figures are in the picture")
    }

    /// The slit (R8, DG-63): a seam on her right side that parts where her right leg pushes through it. In
    /// the stride at tango.parada beat 4, her right leg forward round his foot, seen from in front with the
    /// leader hidden, her right leg is on the right of the picture, and the band 70 to 85 percent of the way
    /// down it (her right thigh and knee) shows skin through the parted slit; in the classic dress, the same
    /// skirt with its seam held shut, that band is cloth. Measured 2026-12-07: the slit dress covers 0.77,
    /// 0.47 and 0.52 of the three rows of that band, the classic 0.99 to 1.00.
    @Test func slitShowsHerRightThighInAStride() async throws {
        var covered: [Dress: Double] = [:]
        for dress in [Dress.slit, .classic] {
            let scene = await CoupleScene.make(me: .leader, human: true, outfit: Outfit(dress: dress, shoes: .court))
            let view = try await coverage(scene, degrees: 0, dress: dress, shoes: .court, bareDress: nil,
                                          bareShoes: .court, name: "slit-stride-\(dress.rawValue)", step: "tango.parada",
                                          beat: 4)
            let band = view.share(rows: 0.70...0.85, columns: 0.5...1)
            print("SLIT-RENDER \(dress.rawValue): her right leg band covered \(band.share) of \(band.count) pixels")
            #expect(band.count > 500, "her right leg is in the picture")
            covered[dress] = band.share
        }
        #expect(try #require(covered[.slit]) < 0.8, "her right thigh shows through the slit in the stride")
        #expect(try #require(covered[.classic]) > 0.95, "the shut seam covers her right leg")
    }

    /// The skirt for a person to look at (DG-154): the slit dress in the stride (tango.parada beat 4), standing
    /// (tango.pause beat 0), and in the frame of the library where her hem comes lowest, each from in front and
    /// both sides, with the torso arrow and axis shown and hidden. Prints the lowest hem point's height over the
    /// floor, its drop below her higher knee and its height over her higher ankle joint, for each frame, and checks the
    /// drawn cloth does not stretch (DG-154): before the cap the stride's columns ran to 1.069 m on 0.700.
    /// Measured 2026-12-08: the thin light line down her slit in the stride is the axis mark (the torso arrow
    /// and axis toggle), seen between her legs; with the marks hidden it is gone.
    @Test func lookAtTheSkirt() async throws {
        let scene = await CoupleScene.make(me: .leader, human: true, outfit: Outfit(dress: .slit, shoes: .court))
        let follower = try #require(scene.follower as? HumanFigure)
        func hem() throws -> (hem: Double, belowKnee: Double, overAnkle: Double) {
            let shape = try #require(follower.skirtShape), legs = try #require(follower.skirtLegs)
            let ring = shape.positions.suffix(Skirt.segments).map(\.y)
            let y = ring.min()!
            return (y, max(legs.knees.left.y, legs.knees.right.y) - y, y - max(legs.ankles.left.y, legs.ankles.right.y))
        }
        // The library frame with the lowest hem, every half beat.
        var lowest = (id: "", beat: 0.0, hem: Double.infinity)
        for step in StepCatalog.library {
            for beat in stride(from: 0.0, through: step.durationBeats, by: 0.5) {
                scene.update(sequence: .single(step), beat: beat, me: .leader, camera: .orbit, orbitDegrees: 0)
                let h = try hem().hem
                if h < lowest.hem { lowest = (step.id, beat, h) }
            }
        }
        let fill = DirectionalLight()
        fill.light.intensity = 2000
        scene.root.addChild(fill)
        defer { fill.removeFromParent() }
        // The classic dress standing from her right, to compare its whole skirt with the slit dress's shut seam.
        let pause = try #require(StepCatalog.library.first { $0.id == "tango.pause" })
        #expect(await follower.wear(dress: .classic, shoes: .court))
        scene.update(sequence: .single(pause), beat: 0, me: .leader, camera: .orbit, orbitDegrees: 270, showMarks: false)
        scene.leader.root.isEnabled = false
        fill.look(at: SIMD3(0, 0.6, 0), from: scene.camera.position(relativeTo: nil), relativeTo: nil)
        try save(try render(scene, size: 768), "look-skirt-classic-tango.pause-0.0-otherside-nomarks")
        scene.leader.root.isEnabled = true
        #expect(await follower.wear(dress: .slit, shoes: .court))
        for (id, beat) in [("tango.parada", 4.0), ("tango.pause", 0.0), (lowest.id, lowest.beat)] {
            let step = try #require(StepCatalog.library.first { $0.id == id })
            for (degrees, view) in [(0.0, "front"), (90.0, "side"), (270.0, "otherside")] {
                for marks in [true, false] {
                    scene.update(sequence: .single(step), beat: beat, me: .leader, camera: .orbit,
                                 orbitDegrees: degrees, showMarks: marks)
                    scene.leader.root.isEnabled = false
                    fill.look(at: SIMD3(0, 0.6, 0), from: scene.camera.position(relativeTo: nil), relativeTo: nil)
                    let image = try render(scene, size: 768)
                    try save(image, "look-skirt-\(id)-\(beat)-\(view)\(marks ? "" : "-nomarks")")
                    scene.leader.root.isEnabled = true
                }
            }
            let h = try hem()
            let open = try #require(follower.skirtShape).openings.compactMap { $0 }.count
            print("SKIRT-OPEN \(id) beat \(beat): \(open) rings open")
            // The cloth's length down each column of vertices, waist to hem, against the skirt's length: the hem
            // hangs level, so where a leg pushes the cloth out the column is longer than the cloth.
            let shape = try #require(follower.skirtShape), length = Skirt.length(thigh: follower.rig.thigh)
            let columns = (0..<Skirt.segments).map { k in
                (1..<Skirt.rings).reduce(0.0) { sum, r in
                    sum + simd_distance(shape.positions[r * Skirt.segments + k], shape.positions[(r - 1) * Skirt.segments + k])
                }
            }
            let cloth = Skirt.cloth(try #require(follower.skirtLegs), length: length)
            print("SKIRT-COLUMNS \(id) beat \(beat): skirt length \(length), cloth \(cloth), columns \(columns.min()!) to \(columns.max()!)")
            #expect(columns.max()! <= cloth + 1e-6, "the drawn skirt stretches \(columns.max()! - cloth) m past its cloth")
            print("SKIRT-HEM \(id) beat \(beat): hem \(h.hem) m over the floor, \(h.belowKnee) below her higher knee, "
                  + "\(h.overAnkle) over her higher ankle joint")
        }
    }

    // MARK: Outfits (DG-67)

    /// Her pixels in one view, and which of them the outfit changes: `dressed` against the same pose with the
    /// part under test left bare. Colour free, so a black dress counts the same as a red one.
    struct Coverage {
        let size: Int
        /// Pixel index to whether the outfit covers it there.
        let cloth: [Int: Bool]
        let dressed: [UInt8]
        let top: Int, bottom: Int

        /// The share of her pixels the outfit covers between two fractions of her height, from the top,
        /// optionally only in a slice of her width (as fractions of her own span in each row, so an arm
        /// reaching into one row does not move the slice in the others).
        func share(rows: ClosedRange<Double>, columns: ClosedRange<Double> = 0...1) -> (share: Double, count: Int) {
            let height = Double(bottom - top)
            var byRow: [Int: [(x: Int, covered: Bool)]] = [:]
            for (i, covered) in cloth {
                let y = i / size, from = Double(y - top) / height
                if rows.contains(from) { byRow[y, default: []].append((i % size, covered)) }
            }
            var inside = 0, covered = 0
            for pixels in byRow.values {
                let lo = pixels.map(\.x).min()!, span = Double(pixels.map(\.x).max()! - lo)
                for p in pixels where columns.contains(Double(p.x - lo) / max(span, 1)) {
                    inside += 1
                    covered += p.covered ? 1 : 0
                }
            }
            return (Double(covered) / Double(max(inside, 1)), inside)
        }

        /// Mean sRGB colour of the covered pixels.
        var clothColour: SIMD3<Double> {
            var sum = SIMD3<Double>(0, 0, 0), n = 0.0
            for (i, covered) in cloth where covered {
                sum += SIMD3(Double(dressed[i * 4]), Double(dressed[i * 4 + 1]), Double(dressed[i * 4 + 2]))
                n += 1
            }
            return sum / max(n, 1)
        }
    }

    /// Renders the follower alone from `degrees` wearing `dress` and `shoes`, then with `bareDress` and
    /// `bareShoes` instead, then without her.
    /// Standing (tango.pause beat 0) unless `step` and `beat` say otherwise.
    func coverage(_ scene: CoupleScene, degrees: Double, dress: Dress?, shoes: Shoes?, bareDress: Dress?,
                  bareShoes: Shoes?, name: String, step id: String = "tango.pause",
                  beat: Double = 0) async throws -> Coverage {
        let follower = try #require(scene.follower as? HumanFigure)
        let step = try #require(StepCatalog.library.first { $0.id == id })
        scene.update(sequence: .single(step), beat: beat, me: .leader, camera: .orbit, orbitDegrees: degrees)
        scene.leader.root.isEnabled = false
        // The scene's one light comes from in front and to her left, and the offscreen renderer has no
        // environment light, so seen from behind she is nearly black and cloth cannot be told from skin.
        // A fill light at the camera, for these pictures only, lights whatever side the camera sees.
        let fill = DirectionalLight()
        fill.light.intensity = 2000
        fill.look(at: SIMD3(0, 1, 0), from: scene.camera.position(relativeTo: nil), relativeTo: nil)
        scene.root.addChild(fill)
        defer {
            scene.leader.root.isEnabled = true
            fill.removeFromParent()
        }
        let size = 512
        #expect(await follower.wear(dress: dress, shoes: shoes))
        let picture = try render(scene, size: size)
        try save(picture, name)
        let dressed = rgba(picture)
        #expect(await follower.wear(dress: bareDress, shoes: bareShoes))
        let barePicture = try render(scene, size: size)
        try save(barePicture, name + "-bare")
        let bare = rgba(barePicture)
        follower.root.isEnabled = false
        let emptyPicture = try render(scene, size: size)
        try save(emptyPicture, name + "-empty")
        let empty = rgba(emptyPicture)
        follower.root.isEnabled = true
        #expect(await follower.wear(dress: dress, shoes: shoes))
        // Alpha counts: the sky is transparent black, the same colour as her darkest skin. Renders repeat
        // exactly, so the slightest change from the empty frame is her; cloth must change a pixel more.
        func differs(_ a: [UInt8], _ b: [UInt8], _ i: Int, by threshold: Int) -> Bool {
            (0..<4).contains { abs(Int(a[i * 4 + $0]) - Int(b[i * 4 + $0])) > threshold }
        }
        var cloth: [Int: Bool] = [:]
        for i in 0..<(size * size) where differs(dressed, empty, i, by: 4) || differs(bare, empty, i, by: 4) {
            cloth[i] = differs(dressed, bare, i, by: 12)
        }
        let rows = cloth.keys.map { $0 / size }
        return Coverage(size: size, cloth: cloth, dressed: dressed, top: try #require(rows.min()),
                        bottom: try #require(rows.max()))
    }

    /// Each dress covers what its cut says, seen standing with the leader hidden: her right thigh (bare in the
    /// slit cuts), her left thigh, and the middle of her upper back (bare in the open back). Measured against
    /// the same pose with no dress painted, so the check does not depend on the cloth's colour.
    @Test(arguments: Dress.allCases)
    func dressCoversWhatItsCutSays(dress: Dress) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true, outfit: Outfit(dress: dress, shoes: .court))
        let front = try await coverage(scene, degrees: 0, dress: dress, shoes: .court, bareDress: nil, bareShoes: .court,
                                       name: "outfit-\(dress.rawValue)-front")
        let back = try await coverage(scene, degrees: 180, dress: dress, shoes: .court, bareDress: nil,
                                      bareShoes: .court, name: "outfit-\(dress.rawValue)-back")
        #expect(front.bottom - front.top > 200, "she fills a fair part of the picture")
        // From in front her right side is the left of the picture. Measured on these pictures: her hips are
        // 47 percent of the way down, her knees 77, and the classic hem 76, so 55 to 68 is thigh in every cut.
        let thighs = 0.55...0.68
        let right = front.share(rows: thighs, columns: 0...0.45), left = front.share(rows: thighs, columns: 0.55...1)
        let upperBack = back.share(rows: Self.upperBack, columns: 0.35...0.65)
        let colour = front.clothColour
        print("OUTFIT \(dress.rawValue): right thigh \(right), left thigh \(left), upper back \(upperBack), colour \(colour)")
        #expect(right.count > 100 && left.count > 100 && upperBack.count > 100)
        #expect(left.share > 0.8, "\(dress.title) covers her left thigh")
        // Standing, the slit's seam is shut (R8): every cut covers her right thigh too.
        #expect(right.share > 0.8, "\(dress.title) covers her right thigh standing")
        if dress == .openBack {
            #expect(upperBack.share < 0.3, "the open back shows her back")
        } else {
            #expect(upperBack.share > 0.8, "\(dress.title) covers her back")
        }
        if dress == .blackVelvet {
            #expect(colour.x < 50 && colour.y < 50 && colour.z < 50, "black velvet is dark: \(colour)")
        } else {
            #expect(colour.x > 1.8 * colour.y && colour.x > 1.8 * colour.z && colour.x > 40, "\(dress.title) is red: \(colour)")
        }
    }

    /// The middle of her upper back, between the shoulder blades and the waist, as fractions of her height
    /// from the top in the view from behind. Measured: her raised arm leaves the rows at 29 percent, her waist is 44.
    static let upperBack = 0.30...0.40

    /// The court shoe covers her feet; the sandal leaves skin between its straps and at the toes.
    @Test func sandalShowsSkinAndCourtShoeCovers() async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        var shares: [Shoes: Double] = [:]
        for shoes in Shoes.allCases {
            let view = try await coverage(scene, degrees: 30, dress: .slit, shoes: shoes, bareDress: .slit,
                                          bareShoes: nil, name: "outfit-shoes-\(shoes.rawValue)")
            let feet = view.share(rows: Self.feet)
            print("OUTFIT shoes \(shoes.rawValue): feet \(feet)")
            #expect(feet.count > 100, "her feet are in the picture")
            shares[shoes] = feet.share
        }
        let court = try #require(shares[.court]), sandal = try #require(shares[.sandal])
        #expect(court > 0.7, "the court shoe covers her feet")
        #expect(sandal < court - 0.2, "the sandal shows skin")
        #expect(sandal > 0.15, "the sandal is there at all")
    }

    /// Her feet, as fractions of her height from the top.
    static let feet = 0.95...1.0

    static let lessonViews: [(Double, String)] = [(45, "closed-side"), (90, "side"), (315, "open-side")]
}

/// Set from the renderer's completion handler, read by the waiting test.
private final class Finished: @unchecked Sendable {
    private let lock = NSLock()
    private var done = false
    var value: Bool { lock.withLock { done } }
    func set() { lock.withLock { done = true } }
}
