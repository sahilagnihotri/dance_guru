import Foundation

public struct BeatAnnotation: Codable, Equatable, Sendable {
    public var recording: String
    public var pattern: RhythmPattern
    public var beats: [Double]
    public var downbeats: [Double]
    public var phraseStarts: [Double]

    public init(recording: String, pattern: RhythmPattern, beats: [Double], downbeats: [Double], phraseStarts: [Double]) {
        self.recording = recording
        self.pattern = pattern
        self.beats = beats
        self.downbeats = downbeats
        self.phraseStarts = phraseStarts
    }
}
