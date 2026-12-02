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
            #expect(url.deletingLastPathComponent().lastPathComponent == step.style.rawValue)
        }
    }

    @Test func allFiguresStartInTheSameShape() throws {
        // With every step ending in its start shape (validator), this makes any two figures chain without a
        // jump. Lessons are left out: they never chain (the generator skips them) and the open and V embrace
        // lessons stand the couple differently on purpose.
        let steps = try StepLibrary.loadBundled().filter { !$0.isLesson }
        guard let first = steps.first else { Issue.record("no steps"); return }
        for step in steps {
            #expect(StepValidator.rolesWithDifferentShape(first.start, step.start) == [], "\(step.id)")
        }
    }
}
