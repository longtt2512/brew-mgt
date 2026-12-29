import Foundation

@MainActor
final class RefreshCoordinator {
    private var busy = false

    var isBusy: Bool {
        busy
    }

    func run<T>(_ operation: () async throws -> T) async throws -> T {
        guard !busy else {
            throw BrewCommandError.busy
        }

        busy = true
        defer { busy = false }

        return try await operation()
    }
}
