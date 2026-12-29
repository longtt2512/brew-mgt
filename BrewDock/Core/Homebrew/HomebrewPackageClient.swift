import Foundation

@MainActor
protocol HomebrewPackageClient {
    func listInstalledFormulae() async throws -> [BrewPackage]
    func listInstalledCasks() async throws -> [BrewPackage]
    func dependents(of packageName: String) async throws -> [String]
    func perform(_ action: PackageAction, on package: BrewPackage) async throws -> BrewCommandResult
    func detectOrphans() async throws -> [String]
}
