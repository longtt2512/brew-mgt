import Foundation

struct BrewCommandResult: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var executablePath: String
    var arguments: [String]
    var stdout: String
    var stderr: String
    var exitCode: Int32
    var startedAt: Date
    var finishedAt: Date

    init(
        id: UUID = UUID(),
        executablePath: String,
        arguments: [String],
        stdout: String,
        stderr: String,
        exitCode: Int32,
        startedAt: Date,
        finishedAt: Date
    ) {
        self.id = id
        self.executablePath = executablePath
        self.arguments = arguments
        self.stdout = stdout
        self.stderr = stderr
        self.exitCode = exitCode
        self.startedAt = startedAt
        self.finishedAt = finishedAt
    }

    var succeeded: Bool {
        exitCode == 0
    }

    var outputText: String {
        [stdout, stderr]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }

    var displayLine: String {
        ([executablePath] + arguments).joined(separator: " ")
    }
}
