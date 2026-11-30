import DanceGuruKit
import Foundation
import Observation
import SwiftData

/// The record button on the Practice screen: records, then saves the video into the Library.
@MainActor
@Observable
final class PracticeRecording {
    enum State: Equatable {
        case idle
        case recording(since: Date)
        case saving
    }

    private(set) var state: State = .idle
    private(set) var savedCount = 0
    private(set) var error: String?

    @ObservationIgnored private let recorder: PracticeRecorder
    @ObservationIgnored private let files: RecordingFiles

    init(recorder: PracticeRecorder, files: RecordingFiles) {
        self.recorder = recorder
        self.files = files
    }

    var isRecording: Bool {
        if case .recording = state { true } else { false }
    }

    func start() async {
        guard state == .idle else { return }
        error = nil
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("rec-\(UUID().uuidString).mov")
        do {
            try await recorder.start(to: temp)
            state = .recording(since: .now)
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Stops and saves. Does nothing when not recording, so it is safe to call on every exit.
    func finish(style: Style, level: Level, context: ModelContext) async {
        guard case .recording(let since) = state else { return }
        state = .saving
        defer { state = .idle }
        do {
            let temp = try await recorder.stop()
            var duration = await Recorders.duration(of: temp)
            if duration <= 0 { duration = Date.now.timeIntervalSince(since) }
            try SessionLibrary.save(temp, duration: duration, style: style, level: level, files: files, context: context)
            savedCount += 1
        } catch {
            self.error = error.localizedDescription
        }
    }
}
