import Foundation
import SwiftData

@Model
final class AppSettings {
    @Attribute(.unique) var id: String
    var autoRefreshEnabled: Bool
    var refreshIntervalSeconds: Double
    var lastSelectedServiceName: String?
    var runActionsWithSudo: Bool = false
    var updatedAt: Date

    init(
        id: String = "default",
        autoRefreshEnabled: Bool = false,
        refreshIntervalSeconds: Double = 30,
        lastSelectedServiceName: String? = nil,
        runActionsWithSudo: Bool = false,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.autoRefreshEnabled = autoRefreshEnabled
        self.refreshIntervalSeconds = refreshIntervalSeconds
        self.lastSelectedServiceName = lastSelectedServiceName
        self.runActionsWithSudo = runActionsWithSudo
        self.updatedAt = updatedAt
    }
}
