import Foundation

@MainActor
protocol HomebrewClient {
    func listServices() async throws -> [BrewService]
    func servicesInfo() async throws -> [BrewServiceInfo]
    func perform(_ action: BrewServiceAction, on serviceName: String, mode: BrewExecutionMode) async throws -> BrewCommandResult
    func cleanupServices() async throws -> BrewCommandResult
}
