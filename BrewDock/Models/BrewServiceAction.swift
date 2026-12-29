import Foundation

enum BrewServiceAction: String, CaseIterable, Codable, Identifiable, Sendable {
    case start
    case stop
    case stopKeep
    case restart
    case kill
    case cleanup
    case upgrade
    case uninstall

    var id: String { rawValue }

    var title: String {
        switch self {
        case .start:     "Start"
        case .stop:      "Stop"
        case .stopKeep:  "Stop Keep"
        case .restart:   "Restart"
        case .kill:      "Kill"
        case .cleanup:   "Cleanup"
        case .upgrade:   "Upgrade"
        case .uninstall: "Uninstall"
        }
    }

    var systemImage: String {
        switch self {
        case .start:     "play.fill"
        case .stop:      "stop.fill"
        case .stopKeep:  "pause.fill"
        case .restart:   "arrow.clockwise"
        case .kill:      "xmark.octagon.fill"
        case .cleanup:   "sparkles"
        case .upgrade:   "arrow.up.circle"
        case .uninstall: "trash"
        }
    }

    var requiresServiceName: Bool {
        self != .cleanup
    }

    var requiresConfirmation: Bool {
        self == .kill || self == .uninstall
    }

    func arguments(serviceName: String? = nil) -> [String] {
        switch self {
        case .start:     ["services", "start",           serviceName ?? ""]
        case .stop:      ["services", "stop",            serviceName ?? ""]
        case .stopKeep:  ["services", "stop", "--keep",  serviceName ?? ""]
        case .restart:   ["services", "restart",         serviceName ?? ""]
        case .kill:      ["services", "kill",            serviceName ?? ""]
        case .cleanup:   ["services", "cleanup"]
        case .upgrade:   ["upgrade",                     serviceName ?? ""]
        case .uninstall: ["uninstall",                   serviceName ?? ""]
        }
    }

    /// Actions shown in the service lifecycle buttons row.
    static var serviceActions: [BrewServiceAction] {
        [.start, .stop, .stopKeep, .restart, .kill]
    }
}
