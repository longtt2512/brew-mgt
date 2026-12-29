import Foundation

struct ServiceLogSnapshot: Identifiable, Hashable, Sendable {
    var id: String { "\(serviceName)|\(path)" }

    var serviceName: String
    var path: String
    var content: String
    var lineCount: Int
    var isTruncated: Bool
    var capturedAt: Date
    var hints: [ServiceLogHint]
}

struct ServiceLogHint: Identifiable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case permissionDenied
        case addressInUse
        case configMissing
        case bindFailure
        case missingFile
    }

    var id: String { kind.rawValue }
    var kind: Kind
    var title: String
    var message: String
    var systemImage: String
}
