import Foundation
import SwiftData

@Model
final class ActionHistory: Identifiable {
    @Attribute(.unique) var id: UUID
    var serviceName: String
    var actionRawValue: String
    var succeeded: Bool
    var exitCode: Int32
    var stdout: String
    var stderr: String
    var commandLine: String?
    var errorMessage: String?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        serviceName: String,
        action: BrewServiceAction,
        succeeded: Bool,
        exitCode: Int32,
        stdout: String,
        stderr: String,
        commandLine: String? = nil,
        errorMessage: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.serviceName = serviceName
        self.actionRawValue = action.rawValue
        self.succeeded = succeeded
        self.exitCode = exitCode
        self.stdout = stdout
        self.stderr = stderr
        self.commandLine = commandLine
        self.errorMessage = errorMessage
        self.createdAt = createdAt
    }

    var action: BrewServiceAction? {
        BrewServiceAction(rawValue: actionRawValue)
    }

    var displayCommandLine: String {
        if let commandLine, !commandLine.isEmpty {
            return commandLine
        }

        guard let action else {
            return "Command not recorded"
        }

        let arguments = action.requiresServiceName
            ? action.arguments(serviceName: serviceName)
            : action.arguments()
        return (["brew"] + arguments).joined(separator: " ")
    }
}
