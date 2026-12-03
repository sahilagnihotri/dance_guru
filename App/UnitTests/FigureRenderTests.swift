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

    /// Her dress is cut away on her right leg and falls below the knee on her left (DG-63). Standing, seen
    /// from in front with the leader hidden, the band of the picture between her hips and her knees shows a
    /// bare thigh on her right (the left of the picture) and red cloth on her left.
    @Test func dressShowsHerRightLegAndCoversHerLeft() async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.pause" })
        scene.update(sequence: .single(step), beat: 0, me: .leader, camera: .orbit, orbitDegrees: 0)
        scene.leader.root.isEnabled = false
        let size = 512
        let picture = try render(scene, size: size)
        try save(picture, "dress-check")
        let with = rgba(picture)
        scene.follower.root.isEnabled = false
        let without = try rgba(render(scene, size: size))
        // Her pixels, by row and column.
        // Her lit pixels, as cloth (red) or skin. Pixels in deep shadow say nothing and are left out.
        var hers = [(x: Int, y: Int, red: Bool)]()
        for y in 0..<size {
            for x in 0..<size {
                let i = (y * size + x) * 4
                guard (0..<3).contains(where: { abs(Int(with[i + $0]) - Int(without[i + $0])) > 24 }) else { continue }
                let r = Int(with[i]), g = Int(with[i + 1]), b = Int(with[i + 2])
                let red = r > 25 && 10 * r > 18 * g && 10 * r > 18 * b
                if red || (r > 60 && r > g && g > b) { hers.append((x, y, red)) }
            }
        }
        let top = try #require(hers.map(\.y).min()), bottom = try #require(hers.map(\.y).max())
        let height = Double(bottom - top)
        #expect(height > 200, "she fills a fair part of the picture")
        // The camera looks down a little, so her thighs above the knee lie 66 to 78 percent of the way down.
        let band = hers.filter { Double($0.y - top) > 0.66 * height && Double($0.y - top) < 0.78 * height }
        let middle = Double(band.map(\.x).reduce(0, +)) / Double(max(band.count, 1))
        let herRight = band.filter { Double($0.x) < middle }, herLeft = band.filter { Double($0.x) >= middle }
        let bareRight = Double(herRight.filter { !$0.red }.count) / Double(max(herRight.count, 1))
        let bareLeft = Double(herLeft.filter { !$0.red }.count) / Double(max(herLeft.count, 1))
        print("DRESS thigh band: her right \(herRight.count) pixels, bare \(bareRight); her left \(herLeft.count) pixels, bare \(bareLeft)")
        #expect(herRight.count > 100 && herLeft.count > 100)
        #expect(bareRight > 0.5, "her right thigh shows through the cut away hem")
        #expect(bareLeft < 0.2, "her left thigh is covered")
    }

    static let lessonViews: [(Double, String)] = [(45, "closed-side"), (90, "side"), (315, "open-side")]
}

/// Set from the renderer's completion handler, read by the waiting test.
private final class Finished: @unchecked Sendable {
    private let lock = NSLock()
    private var done = false
    var value: Bool { lock.withLock { done } }
    func set() { lock.withLock { done = true } }
}
