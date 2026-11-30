import Testing
@testable import DanceGuru

struct LaunchOptionsTests {
    @Test func uiTestingUsesMemoryOnly() {
        guard case .inMemory = LaunchOptions(arguments: ["app", "-ui-testing"]).storage else {
            Issue.record("UI tests must never write to the real store or iCloud")
            return
        }
    }

    @Test func normalLaunchSyncsWithCloudKit() {
        guard case .cloudKit = LaunchOptions(arguments: ["app"]).storage else {
            Issue.record("A normal launch must use the CloudKit store")
            return
        }
    }
}
