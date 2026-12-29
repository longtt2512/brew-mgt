import Foundation
import SwiftData
import Testing
@testable import BrewDock

@MainActor
@Test
func startRecoversLoadedErroredServiceWithRestart() async throws {
    let container = try SwiftDataContainer.make(inMemory: true)
    let client = RecordingHomebrewClient(
        services: [
            BrewService(
                name: "cloudflared",
                status: .error,
                user: "longtruong",
                file: "/Users/longtruong/Library/LaunchAgents/homebrew.mxcl.cloudflared.plist",
                pid: nil,
                exitCode: 1,
                error: nil,
                startedAt: nil,
                updatedAt: nil,
                isFavorite: false,
                lastRefreshedAt: nil,
                info: nil
            )
        ],
        info: [
            BrewServiceInfo(
                name: "cloudflared",
                serviceName: "homebrew.mxcl.cloudflared",
                status: .error,
                user: "longtruong",
                file: "/Users/longtruong/Library/LaunchAgents/homebrew.mxcl.cloudflared.plist",
                pid: nil,
                exitCode: 1,
                error: nil,
                startedAt: nil,
                updatedAt: nil,
                command: "/opt/homebrew/opt/cloudflared/bin/cloudflared",
                workingDirectory: nil,
                rootDirectory: nil,
                logPath: "/opt/homebrew/var/log/cloudflared.log",
                errorLogPath: "/opt/homebrew/var/log/cloudflared.log",
                loaded: true,
                running: false,
                rawFields: [:]
            )
        ]
    )
    let store = ServiceStore(modelContext: container.mainContext, client: client)

    await store.refresh()
    await store.perform(.start, on: "cloudflared")

    #expect(client.performedActions == [.restart])
    #expect(client.performedServiceNames == ["cloudflared"])
    #expect(store.latestResult(for: "cloudflared")?.arguments == ["services", "restart", "cloudflared"])
    #expect(store.history(for: "cloudflared").first?.displayCommandLine == "brew services restart cloudflared")
    #expect(store.feedback?.title == "Service Still Error")
    #expect(store.feedback?.message.contains("/opt/homebrew/var/log/cloudflared.log") == true)
    #expect(store.feedback?.message.contains("Permission denied") == true)
}

@MainActor
@Test
func sudoModeAllowsRootOwnedServiceActions() async throws {
    let container = try SwiftDataContainer.make(inMemory: true)
    let client = RecordingHomebrewClient(
        services: [
            BrewService(
                name: "cloudflared",
                status: .stopped,
                user: "root",
                file: "/Library/LaunchDaemons/homebrew.mxcl.cloudflared.plist",
                pid: nil,
                exitCode: nil,
                error: nil,
                startedAt: nil,
                updatedAt: nil,
                isFavorite: false,
                lastRefreshedAt: nil,
                info: nil
            )
        ],
        info: []
    )
    let store = ServiceStore(modelContext: container.mainContext, client: client)

    await store.refresh()
    await store.perform(.start, on: "cloudflared", useSudo: true)

    #expect(client.performedActions == [.start])
    #expect(client.performedModes == [.sudo])
    #expect(store.history(for: "cloudflared").first?.displayCommandLine == "brew services start cloudflared")
}

@MainActor
@Test
func rootOwnedServiceActionRequiresSudoMode() async throws {
    let container = try SwiftDataContainer.make(inMemory: true)
    let client = RecordingHomebrewClient(
        services: [
            BrewService(
                name: "cloudflared",
                status: .stopped,
                user: "root",
                file: "/Library/LaunchDaemons/homebrew.mxcl.cloudflared.plist",
                pid: nil,
                exitCode: nil,
                error: nil,
                startedAt: nil,
                updatedAt: nil,
                isFavorite: false,
                lastRefreshedAt: nil,
                info: nil
            )
        ],
        info: []
    )
    let store = ServiceStore(modelContext: container.mainContext, client: client)

    await store.refresh()
    await store.perform(.start, on: "cloudflared", useSudo: false)

    #expect(client.performedActions.isEmpty)
    #expect(store.feedback?.title == "Sudo Required")
}

@MainActor
private final class RecordingHomebrewClient: HomebrewClient {
    var services: [BrewService]
    var info: [BrewServiceInfo]
    var performedActions: [BrewServiceAction] = []
    var performedServiceNames: [String] = []
    var performedModes: [BrewExecutionMode] = []

    init(services: [BrewService], info: [BrewServiceInfo]) {
        self.services = services
        self.info = info
    }

    func listServices() async throws -> [BrewService] {
        services
    }

    func servicesInfo() async throws -> [BrewServiceInfo] {
        info
    }

    func perform(_ action: BrewServiceAction, on serviceName: String, mode: BrewExecutionMode) async throws -> BrewCommandResult {
        performedActions.append(action)
        performedServiceNames.append(serviceName)
        performedModes.append(mode)
        return BrewCommandResult(
            executablePath: "brew",
            arguments: action.arguments(serviceName: serviceName),
            stdout: "ok",
            stderr: "",
            exitCode: 0,
            startedAt: Date(),
            finishedAt: Date()
        )
    }

    func cleanupServices() async throws -> BrewCommandResult {
        BrewCommandResult(
            executablePath: "brew",
            arguments: BrewServiceAction.cleanup.arguments(),
            stdout: "ok",
            stderr: "",
            exitCode: 0,
            startedAt: Date(),
            finishedAt: Date()
        )
    }
}
