import Foundation

enum BrewExecutionMode: String, Codable, Sendable {
    case user
    case sudo
}

struct BrewProcessInvocation: Equatable, Sendable {
    var executableURL: URL
    var displayPath: String
    var arguments: [String]
}

enum BrewCommandError: Error, LocalizedError, Equatable {
    case brewNotFound(checkedPaths: [String])
    case processFailed(message: String)
    case commandFailed(BrewCommandResult)
    case jsonParsingFailed(command: [String], message: String)
    case busy

    static let rootUnsupportedMessage = "Root-level Homebrew services need sudo. Enable Run with sudo for the action. BrewDock does not collect or store sudo passwords."
    static let sudoAuthRequiredMessage = "Sudo authorization is required. BrewDock runs sudo non-interactively and does not collect or store passwords. Run `sudo -v` in Terminal, then retry."
    static let permissionDeniedLogGuidance = "If the service log says \"Permission denied\", enable Run with sudo or fix the underlying file permissions. BrewDock does not store sudo passwords."
    static let sudoPermissionDeniedLogGuidance = "If the service log still says \"Permission denied\" while sudo mode is on, fix the underlying file permissions or service configuration. BrewDock does not store sudo passwords."

    var errorDescription: String? {
        switch self {
        case .brewNotFound(let checkedPaths):
            "Homebrew executable was not found. Checked: \(checkedPaths.joined(separator: ", ")). Install Homebrew or make sure brew is on PATH."
        case .processFailed(let message):
            "Could not run the Homebrew command: \(message)"
        case .commandFailed(let result):
            if Self.indicatesSudoAuthRequired(result.stderr) || Self.indicatesSudoAuthRequired(result.stdout) {
                Self.sudoAuthRequiredMessage
            } else if Self.indicatesRootUnsupported(result.stderr) || Self.indicatesRootUnsupported(result.stdout) {
                Self.rootUnsupportedMessage
            } else if result.exitCode == 126 || result.exitCode == 127 {
                "brew executable could not be run. Check the Homebrew installation and PATH."
            } else {
                "brew services command failed with exit code \(result.exitCode). \(result.outputText)"
            }
        case .jsonParsingFailed(_, let message):
            "Homebrew returned JSON that BrewDock could not parse: \(message)"
        case .busy:
            "BrewDock is already refreshing or running a service action."
        }
    }

    static func indicatesRootUnsupported(_ text: String) -> Bool {
        let lower = text.lowercased()
        return lower.contains("sudo")
            || lower.contains("root")
            || lower.contains("permission denied")
            || lower.contains("operation not permitted")
            || lower.contains("not permitted")
    }

    static func indicatesSudoAuthRequired(_ text: String) -> Bool {
        let lower = text.lowercased()
        return lower.contains("a password is required")
            || lower.contains("no tty present")
            || lower.contains("a terminal is required")
            || lower.contains("sudo: a password is required")
    }
}

@MainActor
struct BrewCommandRunner {
    var resolver: any BrewPathResolving

    init(resolver: any BrewPathResolving = BrewPathResolver()) {
        self.resolver = resolver
    }

    func run(_ arguments: [String], mode: BrewExecutionMode = .user) async throws -> BrewCommandResult {
        let executable = try await resolver.resolve()
        let invocation = Self.invocation(for: arguments, executable: executable, mode: mode)
        let result = try await ProcessCapture.run(
            executableURL: invocation.executableURL,
            displayPath: invocation.displayPath,
            arguments: invocation.arguments
        )

        guard result.exitCode == 0 else {
            throw BrewCommandError.commandFailed(result)
        }

        return result
    }

    static func invocation(
        for arguments: [String],
        executable: BrewExecutable,
        mode: BrewExecutionMode
    ) -> BrewProcessInvocation {
        switch mode {
        case .user:
            BrewProcessInvocation(
                executableURL: executable.executableURL,
                displayPath: executable.displayPath,
                arguments: executable.prefixArguments + arguments
            )
        case .sudo:
            BrewProcessInvocation(
                executableURL: URL(filePath: "/usr/bin/sudo"),
                displayPath: "/usr/bin/sudo",
                arguments: ["-n", executable.executableURL.path] + executable.prefixArguments + arguments
            )
        }
    }
}

private enum ProcessCapture {
    static func run(
        executableURL: URL,
        displayPath: String,
        arguments: [String]
    ) async throws -> BrewCommandResult {
        try await Task.detached(priority: .userInitiated) {
            let startedAt = Date()
            let process = Process()
            process.executableURL = executableURL
            process.arguments = arguments

            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            do {
                try process.run()
            } catch {
                throw BrewCommandError.processFailed(message: error.localizedDescription)
            }

            let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()

            let finishedAt = Date()
            return BrewCommandResult(
                executablePath: displayPath,
                arguments: arguments,
                stdout: String(decoding: stdoutData, as: UTF8.self),
                stderr: String(decoding: stderrData, as: UTF8.self),
                exitCode: process.terminationStatus,
                startedAt: startedAt,
                finishedAt: finishedAt
            )
        }.value
    }

    static func exitsZero(executableURL: URL, arguments: [String]) async -> Bool {
        do {
            let result = try await run(
                executableURL: executableURL,
                displayPath: executableURL.path,
                arguments: arguments
            )
            return result.exitCode == 0
        } catch {
            return false
        }
    }
}
