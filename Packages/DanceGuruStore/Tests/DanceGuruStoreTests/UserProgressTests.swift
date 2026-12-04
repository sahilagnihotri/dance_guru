import Foundation
import SwiftData
import Testing
import DanceGuruKit
@testable import DanceGuruStore

@MainActor
@Suite("User progress store")
struct UserProgressTests {
    /// A fresh in-memory store per test. Held for the whole test: SwiftData traps if a context outlives its container.
    let store: ModelContainer

    init() throws {
        store = try DanceGuruSchema.container(storage: .inMemory)
    }

    @Test func newSettingsHaveNoRoleYet() throws {
        let context = store.mainContext
        let settings = try SettingsStore.current(in: context)
        #expect(settings.role == nil)
        #expect(settings.level == .beginner)
        #expect(settings.style == .tango)
        #expect(settings.spokenCount && settings.haptics)
    }

    @Test func settingsPersist() throws {
        let first = ModelContext(store)
        let settings = try SettingsStore.current(in: first)
        settings.role = .follower
        settings.level = .intermediate
        settings.style = .vals
        settings.haptics = false
        try first.save()

        let reopened = try SettingsStore.current(in: ModelContext(store))
        #expect(reopened.role == .follower)
        #expect(reopened.level == .intermediate)
        #expect(reopened.style == .vals)
        #expect(!reopened.haptics)
        #expect(reopened.spokenCount)
    }

    /// DG-75: the follower outfit is a synced setting. Empty on a new record, kept across contexts once set.
    @Test func followerOutfitPersists() throws {
        let first = ModelContext(store)
        let settings = try SettingsStore.current(in: first)
        #expect(settings.followerDress.isEmpty && settings.followerShoes.isEmpty)
        settings.followerDress = "classic"
        settings.followerShoes = "court"
        try first.save()

        let reopened = try SettingsStore.current(in: ModelContext(store))
        #expect(reopened.followerDress == "classic")
        #expect(reopened.followerShoes == "court")
    }

    @Test func currentDoesNotDuplicate() throws {
        let context = store.mainContext
        _ = try SettingsStore.current(in: context)
        _ = try SettingsStore.current(in: context)
        #expect(try context.fetchCount(FetchDescriptor<UserSettings>()) == 1)
    }

    @Test func currentPicksOldestWhenSyncDuplicates() throws {
        // Two devices can each create settings before CloudKit syncs; every device must agree on one.
        let context = store.mainContext
        let newer = UserSettings(createdAt: Date(timeIntervalSince1970: 2_000))
        newer.role = .leader
        let older = UserSettings(createdAt: Date(timeIntervalSince1970: 1_000))
        older.role = .follower
        context.insert(newer)
        context.insert(older)
        try context.save()
        #expect(try SettingsStore.current(in: context).role == .follower)
    }

    @Test func unknownStoredValuesFallBack() throws {
        // A newer app version may sync a style this version does not know.
        let settings = UserSettings()
        settings.styleRaw = "bachata"
        settings.levelRaw = "master"
        settings.roleRaw = "both"
        #expect(settings.style == .tango && settings.level == .beginner && settings.role == nil)
    }

    @Test func everyModelBuildsWithDefaults() throws {
        // CloudKit requires a default for every attribute; these inits take no arguments.
        let context = store.mainContext
        context.insert(UserSettings())
        context.insert(StepProgress())
        context.insert(SavedSession())
        try context.save()
        let session = try #require(try context.fetch(FetchDescriptor<SavedSession>()).first)
        #expect(session.style == .tango && session.level == .beginner && session.durationSeconds == 0)
    }

    @Test func stepProgressRecordsViewAndPractice() throws {
        let context = store.mainContext
        let now = Date(timeIntervalSince1970: 5_000)
        try SettingsStore.markViewed("tango.basic8", at: now, in: context)
        try SettingsStore.markPractised("tango.basic8", in: context)
        try SettingsStore.markPractised("tango.basic8", in: context)
        let all = try context.fetch(FetchDescriptor<StepProgress>())
        #expect(all.count == 1)
        #expect(all.first?.viewedAt == now && all.first?.practisedCount == 2)
    }

    @Test func storageModesPointAtTheRightDatabase() {
        let cloud = DanceGuruSchema.configuration(storage: .cloudKit)
        #expect(cloud.cloudKitContainerIdentifier == "iCloud.se.agnihotri.danceguru" && !cloud.isStoredInMemoryOnly)
        let memory = DanceGuruSchema.configuration(storage: .inMemory)
        #expect(memory.isStoredInMemoryOnly && memory.cloudKitContainerIdentifier == nil)
        let local = DanceGuruSchema.configuration(storage: .localOnly)
        #expect(!local.isStoredInMemoryOnly && local.cloudKitContainerIdentifier == nil)
        // The fallback must not reuse the CloudKit store's file, or it would fight the mirror over it.
        #expect(local.url != cloud.url)
    }
}
