import Foundation

struct DefaultHomebrewClient: HomebrewClient {
    var runner: BrewCommandRunner
    var parser: BrewServiceParser.Type

    init(
        runner: BrewCommandRunner = BrewCommandRunner(),
        parser: BrewServiceParser.Type = BrewServiceParser.self
    ) {
        self.runner = runner
        self.parser = parser
    }

    func listServices() async throws -> [BrewService] {
        let result = try await runner.run(["services", "list", "--json"])
        do {
            return try parser.parseServicesList(Data(result.stdout.utf8), refreshedAt: result.finishedAt)
        } catch {
            throw BrewCommandError.jsonParsingFailed(
                command: result.arguments,
                message: error.localizedDescription
            )
        }
    }

    func servicesInfo() async throws -> [BrewServiceInfo] {
        let result = try await runner.run(["services", "info", "--all", "--json"])
        do {
            return try parser.parseServicesInfo(Data(result.stdout.utf8))
        } catch {
            throw BrewCommandError.jsonParsingFailed(
                command: result.arguments,
                message: error.localizedDescription
            )
        }
    }

    func perform(_ action: BrewServiceAction, on serviceName: String, mode: BrewExecutionMode = .user) async throws -> BrewCommandResult {
        precondition(action.requiresServiceName, "Use cleanupServices() for cleanup.")
        return try await runner.run(action.arguments(serviceName: serviceName), mode: mode)
    }

    func cleanupServices() async throws -> BrewCommandResult {
        try await runner.run(BrewServiceAction.cleanup.arguments())
    }
}
