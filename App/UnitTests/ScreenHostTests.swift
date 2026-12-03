import SwiftData
import SwiftUI
import Testing
import UIKit
import DanceGuruKit
import DanceGuruStore
@testable import DanceGuru

/// Puts a screen in a real window inside the app and lets it run, so the figures, the spoken counts,
/// the haptics and every control are built as they are when a dancer opens it. UI tests cannot run
/// on My Mac (Designed for iPhone), and unit tests can, so this is the Mac's check that a screen opens
/// without stopping the app. SwiftUI's Stepper did exactly that on the Mac (a stack overflow while
/// building its style), which is why the app uses CountStepper.
@MainActor
struct ScreenHostTests {
    private func host(_ view: some View, for seconds: Double = 2) async throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        try await Task.sleep(for: .seconds(seconds))
        window.isHidden = true
        window.rootViewController = nil
    }

    @Test(arguments: [Role.leader, Role.follower])
    func theFirstLessonPlaysForAFewSecondsWithoutStopping(role: Role) async throws {
        let step = try #require(StepCatalog.steps(style: .tango, level: .beginner).first)
        try await host(NavigationStack { LearnView(step: step, role: role) }, for: 3)
    }

    @Test func practiceWithTheBuiltInRhythmShowsItsTempoControlWithoutStopping() async throws {
        let model = PracticeModel(style: .tango, level: .beginner)
        await model.useBuiltInRhythm().value
        defer { model.stop() }
        #expect(model.source == .builtIn, "the tempo control only shows with the built-in rhythm")
        let recording = PracticeRecording(recorder: SyntheticRecorder(), files: .forLaunch(uiTesting: true))
        let container = try ModelContainer(for: SavedSession.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        try await host(NavigationStack { PracticeContent(model: model, recording: recording, role: .leader) }
            .modelContainer(container))
    }
}

struct CountStepperTests {
    @Test func aStepStaysInsideTheRange() {
        #expect(CountStepper<Int>.stepped(3, by: 1, in: 1...8) == 4)
        #expect(CountStepper<Int>.stepped(8, by: 1, in: 1...8) == 8)
        #expect(CountStepper<Int>.stepped(1, by: -1, in: 1...8) == 1)
        #expect(CountStepper<Double>.stepped(198, by: 4, in: 60...200) == 200)
        #expect(CountStepper<Double>.stepped(62, by: -4, in: 60...200) == 60)
    }
}
