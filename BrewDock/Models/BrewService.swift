import Foundation

struct BrewService: Codable, Hashable, Identifiable, Sendable {
    var id: String { name }

    var name: String
    var status: BrewServiceStatus
    var user: String?
    var file: String?
    var pid: Int?
    var exitCode: Int?
    var error: String?
    var startedAt: Date?
    var updatedAt: Date?
    var isFavorite: Bool
    var lastRefreshedAt: Date?
    var info: BrewServiceInfo?

    var pidText: String {
        pid.map(String.init) ?? "-"
    }

    var userText: String {
        user?.isEmpty == false ? user! : "-"
    }

    var fileText: String {
        file?.isEmpty == false ? file! : "-"
    }

    var needsRestartForStartRecovery: Bool {
        status.isError && info?.loaded == true
    }

    func applying(info: BrewServiceInfo) -> BrewService {
        var copy = self
        copy.info = info
        copy.user = copy.user ?? info.user
        copy.file = copy.file ?? info.file
        copy.pid = copy.pid ?? info.pid
        copy.exitCode = copy.exitCode ?? info.exitCode
        copy.error = copy.error ?? info.error
        copy.startedAt = copy.startedAt ?? info.startedAt
        copy.updatedAt = copy.updatedAt ?? info.updatedAt

        if case .unknown = copy.status, let status = info.status {
            copy.status = status
        }

        return copy
    }
}
