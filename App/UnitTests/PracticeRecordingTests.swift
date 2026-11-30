import AVFoundation
import Foundation
import SwiftData
import Testing
import DanceGuruKit
import DanceGuruStore
@testable import DanceGuru

@MainActor
struct PracticeRecordingTests {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("rec-\(UUID().uuidString)")

    @Test func syntheticMovieLastsAsLongAsAsked() async throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let url = root.appendingPathComponent("m.mov")
        try await SyntheticRecorder.writeVideo(to: url, seconds: 2)
        let asset = AVURLAsset(url: url)
        #expect(abs(try await asset.load(.duration).seconds - 2) < 0.1)
        #expect(try await asset.loadTracks(withMediaType: .video).count == 1, "a playable video track")
    }

    @Test func finishingSavesOneSessionIntoTheLibrary() async throws {
        let files = RecordingFiles(folder: root.appendingPathComponent("Recordings"))
        let context = ModelContext(try DanceGuruSchema.container(storage: .inMemory))
        let rec = PracticeRecording(recorder: SyntheticRecorder(), files: files)

        await rec.start()
        #expect(rec.isRecording)
        await rec.finish(style: .milonga, level: .beginner, context: context)

        #expect(rec.state == .idle && rec.savedCount == 1 && rec.error == nil)
        let saved = try context.fetch(FetchDescriptor<SavedSession>())
        #expect(saved.count == 1)
        #expect(saved.first?.style == .milonga)
        #expect((saved.first?.durationSeconds ?? 0) >= 0.4, "the movie's own length is stored")
        #expect(files.exists(saved.first?.videoFileName ?? ""))
    }

    @Test func finishingWhenNotRecordingSavesNothing() async throws {
        // Invariant: Stop and leaving the tab both call finish; only a real recording may become a session.
        let context = ModelContext(try DanceGuruSchema.container(storage: .inMemory))
        let rec = PracticeRecording(recorder: SyntheticRecorder(),
                                    files: RecordingFiles(folder: root.appendingPathComponent("Recordings")))
        await rec.finish(style: .tango, level: .beginner, context: context)
        #expect(rec.savedCount == 0)
        #expect(rec.error == nil, "a stray Stop shows no error")
        #expect(try context.fetch(FetchDescriptor<SavedSession>()).isEmpty)
    }

    @Test func anUnreadableMovieKeepsTheRecordingTimeAsItsLength() async throws {
        let files = RecordingFiles(folder: root.appendingPathComponent("Recordings"))
        let context = ModelContext(try DanceGuruSchema.container(storage: .inMemory))
        let rec = PracticeRecording(recorder: GarbageRecorder(), files: files)
        await rec.start()
        try await Task.sleep(for: .milliseconds(50))
        await rec.finish(style: .tango, level: .beginner, context: context)
        let d = try context.fetch(FetchDescriptor<SavedSession>()).first?.durationSeconds ?? 0
        #expect(d >= 0.04 && d < 5, "falls back to the wall clock, got \(d)")
    }
}

/// Writes bytes that are not a movie, so the asset's length cannot be read.
@MainActor
private final class GarbageRecorder: PracticeRecorder {
    private var url: URL?
    func start(to url: URL) async throws { self.url = url }
    func stop() async throws -> URL {
        guard let url else { throw RecorderError.notRecording }
        try Data("not a movie".utf8).write(to: url)
        return url
    }
}
