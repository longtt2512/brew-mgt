import Foundation

struct BrewExecutable: Equatable, Sendable {
    var executableURL: URL
    var prefixArguments: [String]
    var displayPath: String
}

@MainActor
protocol BrewPathResolving {
    func resolve() async throws -> BrewExecutable
}

struct BrewPathResolver: BrewPathResolving {
    private let directCandidatePaths: [String]
    private let isExecutableFile: (String) -> Bool
    private let envProbe: () async -> Bool

    init(
        directCandidatePaths: [String] = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"],
        isExecutableFile: @escaping (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) },
        envProbe: @escaping () async -> Bool = {
            await ProcessCaptureProxy.exitsZero(
                executableURL: URL(filePath: "/usr/bin/env"),
                arguments: ["brew", "--version"]
            )
        }
    ) {
        self.directCandidatePaths = directCandidatePaths
        self.isExecutableFile = isExecutableFile
        self.envProbe = envProbe
    }

    func resolve() async throws -> BrewExecutable {
        for path in directCandidatePaths where isExecutableFile(path) {
            return BrewExecutable(
                executableURL: URL(filePath: path),
                prefixArguments: [],
                displayPath: path
            )
        }

        if isExecutableFile("/usr/bin/env"), await envProbe() {
            return BrewExecutable(
                executableURL: URL(filePath: "/usr/bin/env"),
                prefixArguments: ["brew"],
                displayPath: "/usr/bin/env brew"
            )
        }

        throw BrewCommandError.brewNotFound(
            checkedPaths: directCandidatePaths + ["/usr/bin/env brew"]
        )
    }
}

private enum ProcessCaptureProxy {
    static func exitsZero(executableURL: URL, arguments: [String]) async -> Bool {
        await ProcessCaptureBridge.exitsZero(executableURL: executableURL, arguments: arguments)
    }
}

private enum ProcessCaptureBridge {
    static func exitsZero(executableURL: URL, arguments: [String]) async -> Bool {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let process = Process()
                process.executableURL = executableURL
                process.arguments = arguments
                process.standardOutput = Pipe()
                process.standardError = Pipe()

                do {
                    try process.run()
                    process.waitUntilExit()
                    continuation.resume(returning: process.terminationStatus == 0)
                } catch {
                    continuation.resume(returning: false)
                }
            }
        }
    }
}
