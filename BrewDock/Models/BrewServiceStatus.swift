import Foundation

enum BrewServiceStatus: Hashable, Codable, Sendable {
    case started
    case stopped
    case error
    case unknown(String)

    init(rawValue: String?) {
        let original = rawValue?.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = original?.lowercased() ?? ""

        switch normalized {
        case "started", "running", "loaded":
            self = .started
        case "stopped", "none", "not loaded", "not_started", "not started":
            self = .stopped
        case "error", "failed", "failure", "crashed":
            self = .error
        default:
            self = .unknown(original?.isEmpty == false ? original! : "unknown")
        }
    }

    var rawValue: String {
        switch self {
        case .started:
            "started"
        case .stopped:
            "stopped"
        case .error:
            "error"
        case .unknown(let raw):
            raw
        }
    }

    var title: String {
        switch self {
        case .started:
            "Running"
        case .stopped:
            "Stopped"
        case .error:
            "Error"
        case .unknown(let raw):
            raw.isEmpty ? "Unknown" : raw.capitalized
        }
    }

    var isRunning: Bool {
        if case .started = self {
            return true
        }
        return false
    }

    var isStopped: Bool {
        if case .stopped = self {
            return true
        }
        return false
    }

    var isError: Bool {
        if case .error = self {
            return true
        }
        return false
    }
}
