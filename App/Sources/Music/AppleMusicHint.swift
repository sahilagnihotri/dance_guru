import DanceGuruStore
import Foundation

/// Apple Music songs (DG-50). MusicKit gives an app no audio samples of the songs it plays, so Dance
/// Guru cannot find the beat of an Apple Music song from a file the way it does for a recording. What it
/// can do is link to the song Shazam named (`SHMediaItem.appleMusicURL`: "A link to the Apple Music page
/// that contains the full information for the song", Apple documentation, checked 2026-12-02) and say how
/// to dance to it: start it in Apple Music, then use Practice's Listen to music, which follows any music
/// playing in the room through the microphone.
enum AppleMusicHint {
    /// Said under the Apple Music link on a song's detail screen.
    static let explanation = "Dance Guru cannot read the sound of an Apple Music song, so it cannot find the beat from the song itself. Start the song in Apple Music, come back here, then tap Practise by listening, which opens Practice and starts Listen to music. Dance Guru follows the song through the microphone, so play it out loud near the phone."

    /// The Apple Music page for a song Shazam named, nil when Shazam gave none.
    static func link(for song: SavedSong) -> URL? { song.appleMusicURL }
}
