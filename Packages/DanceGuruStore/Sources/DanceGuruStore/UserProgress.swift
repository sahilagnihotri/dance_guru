import Foundation
import SwiftData
import DanceGuruKit

// CloudKit rules for every model here: each attribute has a default, nothing is unique, and enums are stored
// as raw strings so a value from a newer app version falls back instead of failing to decode.

@Model
public final class UserSettings {
    public var createdAt: Date = Date.distantPast
    /// Empty until the dancer picks a role on first launch.
    var roleRaw: String = ""
    var levelRaw: String = Level.beginner.rawValue
    var styleRaw: String = Style.tango.rawValue
    public var spokenCount: Bool = true
    public var haptics: Bool = true
    /// Rigged human models on the Learn and Practice stages, or the mannequins with their simpler shapes.
    public var humanFigures: Bool = true
    /// The human follower's dress and shoes, as the app's `Dress` and `Shoes` raw values (DG-75). Kept here
    /// rather than in `UserDefaults` so the choice syncs like the rest. Empty until chosen, which the app
    /// reads as its standard outfit; an unknown value from a newer version reads the same way.
    public var followerDress: String = ""
    public var followerShoes: String = ""

    public init(createdAt: Date = .now) {
        self.createdAt = createdAt
    }

    public var role: Role? {
        get { Role(rawValue: roleRaw) }
        set { roleRaw = newValue?.rawValue ?? "" }
    }

    public var level: Level {
        get { Level(rawValue: levelRaw) ?? .beginner }
        set { levelRaw = newValue.rawValue }
    }

    public var style: Style {
        get { Style(rawValue: styleRaw) ?? .tango }
        set { styleRaw = newValue.rawValue }
    }
}

@Model
public final class StepProgress {
    public var stepId: String = ""
    public var viewedAt: Date?
    public var practisedCount: Int = 0

    public init(stepId: String = "") {
        self.stepId = stepId
    }
}

@Model
public final class SavedSession {
    public var id: UUID = UUID()
    public var createdAt: Date = Date.distantPast
    var styleRaw: String = Style.tango.rawValue
    var levelRaw: String = Level.beginner.rawValue
    /// File name inside the app's Documents folder. Videos stay on the device; only this record syncs.
    public var videoFileName: String = ""
    public var durationSeconds: Double = 0

    public init(createdAt: Date = .now) {
        self.createdAt = createdAt
    }

    public var style: Style {
        get { Style(rawValue: styleRaw) ?? .tango }
        set { styleRaw = newValue.rawValue }
    }

    public var level: Level {
        get { Level(rawValue: levelRaw) ?? .beginner }
        set { levelRaw = newValue.rawValue }
    }
}

public enum DanceGuruSchema {
    public static let cloudKitContainer = "iCloud.se.agnihotri.danceguru"
    public static let models: [any PersistentModel.Type] = [UserSettings.self, StepProgress.self, SavedSession.self, SavedSong.self]

    public enum Storage: Sendable {
        /// Tests and UI tests: nothing touches disk or iCloud.
        case inMemory
        /// The private CloudKit database, mirrored to a local store.
        case cloudKit
        /// A separate on-device store, used only if the CloudKit store cannot open.
        case localOnly
    }

    public static func configuration(storage: Storage) -> ModelConfiguration {
        let schema = Schema(models)
        switch storage {
        case .inMemory:
            return ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        case .cloudKit:
            return ModelConfiguration(schema: schema, cloudKitDatabase: .private(cloudKitContainer))
        case .localOnly:
            return ModelConfiguration("local", schema: schema, cloudKitDatabase: .none)
        }
    }

    public static func container(storage: Storage) throws -> ModelContainer {
        try ModelContainer(for: Schema(models), configurations: [configuration(storage: storage)])
    }
}

public enum SettingsStore {
    /// The one settings record. If sync brought in several, the oldest wins on every device.
    public static func current(in context: ModelContext) throws -> UserSettings {
        var oldest = FetchDescriptor<UserSettings>(sortBy: [SortDescriptor(\.createdAt)])
        oldest.fetchLimit = 1
        if let found = try context.fetch(oldest).first { return found }
        let created = UserSettings()
        context.insert(created)
        return created
    }

    public static func markViewed(_ stepId: String, at date: Date = .now, in context: ModelContext) throws {
        try progress(for: stepId, in: context).viewedAt = date
    }

    public static func markPractised(_ stepId: String, in context: ModelContext) throws {
        try progress(for: stepId, in: context).practisedCount += 1
    }

    static func progress(for stepId: String, in context: ModelContext) throws -> StepProgress {
        let match = FetchDescriptor<StepProgress>(predicate: #Predicate { $0.stepId == stepId })
        if let found = try context.fetch(match).first { return found }
        let created = StepProgress(stepId: stepId)
        context.insert(created)
        return created
    }
}
