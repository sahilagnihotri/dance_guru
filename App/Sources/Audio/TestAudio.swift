import Foundation

/// Whether this launch is a test run, in which the app makes no sound: UI tests launch it with
/// `-ui-testing`, and unit tests host it with XCTest loaded. Everything still plays and keeps time,
/// only at zero volume, so the tests exercise the same code the dancer hears.
enum TestAudio {
    static let muted = isMuted(arguments: ProcessInfo.processInfo.arguments,
                               environment: ProcessInfo.processInfo.environment,
                               xcTestLoaded: NSClassFromString("XCTestCase") != nil)

    static func isMuted(arguments: [String], environment: [String: String], xcTestLoaded: Bool) -> Bool {
        arguments.contains(LaunchOptions.uiTestingFlag)
            || environment["XCTestConfigurationFilePath"] != nil
            || xcTestLoaded
    }
}
