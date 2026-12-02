import AVFoundation
import Testing
@testable import DanceGuru

/// Test runs make no sound: the rhythm, songs and spoken counts play at zero volume.
@MainActor
struct TestAudioTests {
    @Test func aTestRunIsMutedAndANormalLaunchIsNot() {
        #expect(TestAudio.muted)
        #expect(TestAudio.isMuted(arguments: ["-ui-testing"], environment: [:], xcTestLoaded: false))
        #expect(TestAudio.isMuted(arguments: [], environment: ["XCTestConfigurationFilePath": "x"], xcTestLoaded: false))
        #expect(!TestAudio.isMuted(arguments: ["DanceGuru"], environment: [:], xcTestLoaded: false))
    }

    @Test func theRhythmPlaysSilentlyInTests() throws {
        let engine = AVAudioEngine()
        let player = RhythmPlayer(engine: engine, latency: { 0 })
        try player.start(style: .tango, bpm: 120, activateSession: false)
        defer { player.stop() }
        #expect(engine.mainMixerNode.outputVolume == 0)
    }

    @Test func spokenCountsAreSilentInTestsAndAudibleOtherwise() {
        #expect(CountingAids.utterance(3).volume == 0)
        #expect(CountingAids.utterance(3, muted: false).volume == 1)
    }

    @Test func recordingsPlayMutedInTests() {
        let url = URL(fileURLWithPath: "/nonexistent.mov")
        #expect(SessionPlayerView.player(for: url).isMuted)
        #expect(!SessionPlayerView.player(for: url, muted: false).isMuted)
    }
}
