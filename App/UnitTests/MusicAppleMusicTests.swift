import DanceGuruStore
import Foundation
import SwiftData
import Testing
@testable import DanceGuru

/// Apple Music songs (DG-50): a link and honest copy, not beat tracking from a file.
@MainActor
struct MusicAppleMusicTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    init() throws { container = try DanceGuruSchema.container(storage: .inMemory) }

    @Test func aSongShazamNamedWithALinkOffersItAndAnUnnamedOneDoesNot() throws {
        let s = SavedSong()
        context.insert(s)
        #expect(AppleMusicHint.link(for: s) == nil, "an unnamed song has no Apple Music page")
        try MusicLibrary.apply(FakeMatcher.testTango, to: s, context: context)
        #expect(AppleMusicHint.link(for: s) == URL(string: "https://music.apple.com/test"),
                "the link Shazam gave is the one offered")
        try MusicLibrary.apply(SongMatch(title: "No Link", artist: "A"), to: s, context: context)
        #expect(AppleMusicHint.link(for: s) == nil, "a match without a link removes the offer")
    }

    @Test func theCopyTellsTheDancerHowToDanceToIt() {
        let t = AppleMusicHint.explanation
        #expect(t.contains("Apple Music"))
        #expect(t.contains("Listen to music"), "names the Practice mode that works")
        #expect(t.contains("microphone"), "says why the song must be out loud")
        #expect(t.contains("cannot find the beat"), "says plainly that the song itself is not tracked")
        for dash in ["\u{2014}", "\u{2013}", " - "] { #expect(!t.contains(dash), "no dashes in prose") }
    }
}
