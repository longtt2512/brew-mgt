import Foundation

struct BrewServiceInfo: Codable, Hashable, Identifiable, Sendable {
    var id: String { name }

    var name: String
    var serviceName: String?
    var status: BrewServiceStatus?
    var user: String?
    var file: String?
    var pid: Int?
    var exitCode: Int?
    var error: String?
    var startedAt: Date?
    var updatedAt: Date?
    var command: String?
    var workingDirectory: String?
    var rootDirectory: String?
    var logPath: String?
    var errorLogPath: String?
    var loaded: Bool?
    var running: Bool?
    var rawFields: [String: String]
}
