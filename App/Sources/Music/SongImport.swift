import Foundation

/// An audio file picked in Files, made into a library song: read through its security scope, then
/// written as mono AAC m4a so every song in the library has one format.
enum SongImport {
    /// Longest file imported. The whole file is read into memory once for conversion and once for the
    /// beat analysis (mono floats at 44.1 kHz, about 10 MB a minute), so a long DJ mix is refused.
    static let maximumSeconds = 20.0 * 60

    /// Converts `source` into `destination` and returns its length in seconds. Throws
    /// `AudioFileError.unreadable` for a file the system cannot decode, such as a text file or a
    /// protected purchase, and writes nothing then.
    @concurrent
    static func convert(_ source: URL, to destination: URL, maximumSeconds: Double = maximumSeconds) async throws -> Double {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let length = AudioFileReader.duration(of: source)
        guard length > 0 else { throw AudioFileError.unreadable }
        guard length <= maximumSeconds else { throw AudioFileError.tooLong(minutes: Int((maximumSeconds / 60).rounded(.up))) }
        let audio = try AudioFileReader.read(source, sampleRate: 44_100)
        guard !audio.samples.isEmpty else { throw AudioFileError.noAudio }
        do {
            try AudioFileWriter.write(audio.samples, sampleRate: audio.sampleRate, to: destination)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
        return audio.seconds
    }
}
