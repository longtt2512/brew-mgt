import SwiftData
import Testing
@testable import BrewDock

@MainActor
@Test
func storesServicePreferenceAndActionHistory() throws {
    let container = try SwiftDataContainer.make(inMemory: true)
    let context = container.mainContext

    let preference = ServicePreference(serviceName: "redis", isFavorite: true)
    let history = ActionHistory(
        serviceName: "redis",
        action: .restart,
        succeeded: true,
        exitCode: 0,
        stdout: "started",
        stderr: "",
        commandLine: "/opt/homebrew/bin/brew services restart redis"
    )

    context.insert(preference)
    context.insert(history)
    try context.save()

    let preferences = try context.fetch(FetchDescriptor<ServicePreference>())
    let histories = try context.fetch(FetchDescriptor<ActionHistory>())

    #expect(preferences.count == 1)
    #expect(preferences[0].serviceName == "redis")
    #expect(preferences[0].isFavorite)
    #expect(histories.count == 1)
    #expect(histories[0].action == .restart)
    #expect(histories[0].succeeded)
    #expect(histories[0].displayCommandLine == "/opt/homebrew/bin/brew services restart redis")
}
