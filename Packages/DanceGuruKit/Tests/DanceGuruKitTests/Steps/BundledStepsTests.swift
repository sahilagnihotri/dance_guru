import Foundation
import Testing
@testable import DanceGuruKit

@Suite("Bundled step content")
struct BundledStepsTests {
    @Test func bundledStepsHaveNoIssues() throws {
        let steps = try StepLibrary.loadBundled()
        #expect(!steps.isEmpty)
        #expect(StepValidator.issues(in: steps) == [])
    }

    @Test func everyBundledStepAwaitsTeacherReview() throws {
        for step in try StepLibrary.loadBundled() {
            #expect(step.reviewed == false, "\(step.id) is marked reviewed before a teacher has checked it")
        }
    }

    @Test func noAdvancedContentInReleaseOne() throws {
        for step in try StepLibrary.loadBundled() {
            #expect(step.level < .advanced, "\(step.id)")
        }
    }

    @Test func fileNameMatchesIdAndFolderMatchesStyle() throws {
        let urls = try StepLibrary.bundledFileURLs()
        for url in urls {
            let step = try StepLibrary.decode(.init(contentsOf: url))
            #expect(url.deletingPathExtension().lastPathComponent == step.id)
            // Each style has its own folder, named by the style's raw value up to its first dot:
            // steps/tango, steps/milonga, steps/vals and steps/ballroom for "ballroom.tango".
            #expect(url.deletingLastPathComponent().lastPathComponent == step.style.stepsFolder, "\(step.id)")
            #expect(step.id.hasPrefix(step.style.stepsFolder + "."), "\(step.id) in \(step.style)")
            #expect(step.dance == step.style.dance, "\(step.id): dance \(step.dance), style \(step.style)")
        }
    }

    @Test func allFiguresStartInTheSameShape() throws {
        // With every step ending in its start shape (validator), this makes any two figures of a dance chain
        // without a jump. Lessons are left out: they never chain (the generator skips them) and the open and V
        // embrace lessons stand the couple differently on purpose. Each dance has its own shape: ballroom
        // stands in its offset hold (DG-66), Argentine tango in its close embrace, and a practice sequence
        // never mixes dances.
        let steps = try StepLibrary.loadBundled().filter { !$0.isLesson }
        for dance in Dance.allCases {
            let ofDance = steps.filter { $0.dance == dance }
            guard let first = ofDance.first else { Issue.record("no \(dance) figures"); continue }
            for step in ofDance {
                #expect(StepValidator.rolesWithDifferentShape(first.start, step.start) == [], "\(step.id)")
            }
        }
    }
}
