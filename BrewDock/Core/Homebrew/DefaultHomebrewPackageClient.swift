import Foundation

@MainActor
struct DefaultHomebrewPackageClient: HomebrewPackageClient {
    var runner: BrewCommandRunner

    init(runner: BrewCommandRunner = BrewCommandRunner()) {
        self.runner = runner
    }

    func listInstalledFormulae() async throws -> [BrewPackage] {
        let infoResult = try await runner.run(["info", "--json=v2", "--installed"])
        let outdatedInfo: BrewPackageParser.OutdatedInfo
        if let outdatedResult = try? await runner.run(["outdated", "--json"]) {
            outdatedInfo = (try? BrewPackageParser.parseOutdated(Data(outdatedResult.stdout.utf8)))
                ?? BrewPackageParser.OutdatedInfo()
        } else {
            outdatedInfo = BrewPackageParser.OutdatedInfo()
        }
        var packages = try BrewPackageParser.parseInstalledFormulae(
            Data(infoResult.stdout.utf8),
            outdatedInfo: outdatedInfo
        )

        let prefix = Self.brewPrefix()
        let paths = packages.map { "\(prefix)/Cellar/\($0.name)/\($0.installedVersion)" }
        let sizes = await Self.computeSizes(paths: paths)

        packages = packages.map { pkg in
            var copy = pkg
            let path = "\(prefix)/Cellar/\(pkg.name)/\(pkg.installedVersion)"
            copy.installedPath = path
            copy.installedSizeBytes = sizes[path]
            return copy
        }

        return packages
    }

    func listInstalledCasks() async throws -> [BrewPackage] {
        let caskResult = try await runner.run(["list", "--cask", "--versions"])
        let outdatedInfo: BrewPackageParser.OutdatedInfo
        if let outdatedResult = try? await runner.run(["outdated", "--cask", "--json"]) {
            outdatedInfo = (try? BrewPackageParser.parseOutdated(Data(outdatedResult.stdout.utf8)))
                ?? BrewPackageParser.OutdatedInfo()
        } else {
            outdatedInfo = BrewPackageParser.OutdatedInfo()
        }
        var packages = BrewPackageParser.parseCaskList(caskResult.stdout, outdatedInfo: outdatedInfo)

        let prefix = Self.brewPrefix()
        let paths = packages.map { "\(prefix)/Caskroom/\($0.name)/\($0.installedVersion)" }
        let sizes = await Self.computeSizes(paths: paths)

        packages = packages.map { pkg in
            var copy = pkg
            let path = "\(prefix)/Caskroom/\(pkg.name)/\(pkg.installedVersion)"
            copy.installedPath = path
            copy.installedSizeBytes = sizes[path]
            return copy
        }

        return packages
    }

    func dependents(of packageName: String) async throws -> [String] {
        let result = try await runner.run(["uses", "--installed", packageName])
        return BrewPackageParser.parseDependents(result.stdout)
    }

    func perform(_ action: PackageAction, on package: BrewPackage) async throws -> BrewCommandResult {
        try await runner.run(action.arguments(for: package))
    }

    func detectOrphans() async throws -> [String] {
        let result = try await runner.run(["autoremove", "--dry-run"])
        return BrewPackageParser.parseOrphans(result.stdout + result.stderr)
    }

    // MARK: - Helpers

    private static func brewPrefix() -> String {
        FileManager.default.fileExists(atPath: "/opt/homebrew/Cellar")
            ? "/opt/homebrew"
            : "/usr/local"
    }

    /// Runs `du -sk` on all paths in one process call and returns path → bytes.
    private nonisolated static func computeSizes(paths: [String]) async -> [String: Int] {
        let existing = paths.filter { FileManager.default.fileExists(atPath: $0) }
        guard !existing.isEmpty else { return [:] }

        return await Task.detached(priority: .utility) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/du")
            process.arguments = ["-sk"] + existing

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = Pipe()

            guard (try? process.run()) != nil else { return [:] }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()

            var result: [String: Int] = [:]
            let output = String(decoding: data, as: UTF8.self)
            for line in output.components(separatedBy: "\n") {
                let parts = line.components(separatedBy: "\t")
                guard parts.count >= 2,
                      let kb = Int(parts[0].trimmingCharacters(in: .whitespaces))
                else { continue }
                let path = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
                result[path] = kb * 1024
            }
            return result
        }.value
    }
}
