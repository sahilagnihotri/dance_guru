import SwiftData
import SwiftUI
import DanceGuruStore

@main
struct DanceGuruApp: App {
    let container: ModelContainer

    init() {
        container = LaunchOptions(arguments: ProcessInfo.processInfo.arguments).makeContainer()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}

/// How this launch stores data. UI tests pass `-ui-testing` to start from an empty in-memory store.
struct LaunchOptions {
    static let uiTestingFlag = "-ui-testing"
    let storage: DanceGuruSchema.Storage
    let isUITesting: Bool

    init(arguments: [String]) {
        isUITesting = arguments.contains(Self.uiTestingFlag)
        storage = isUITesting ? .inMemory : .cloudKit
    }

    static var current: LaunchOptions { LaunchOptions(arguments: ProcessInfo.processInfo.arguments) }

    func makeContainer() -> ModelContainer {
        do {
            return try DanceGuruSchema.container(storage: storage)
        } catch {
            // Keep the app usable on this device; progress stays local until the CloudKit store opens again.
            do {
                return try DanceGuruSchema.container(storage: .localOnly)
            } catch {
                fatalError("No store could be opened: \(error)")
            }
        }
    }
}
