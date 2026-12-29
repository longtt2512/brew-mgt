import Foundation

@MainActor
struct ServiceActionExecutor {
    var client: any HomebrewClient

    init(client: any HomebrewClient) {
        self.client = client
    }

    func execute(_ action: BrewServiceAction, serviceName: String, mode: BrewExecutionMode) async throws -> BrewCommandResult {
        try await client.perform(action, on: serviceName, mode: mode)
    }

    func cleanup() async throws -> BrewCommandResult {
        try await client.cleanupServices()
    }
}
