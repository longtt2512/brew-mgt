import Foundation

enum BrewServiceParser {
    enum ParseError: LocalizedError {
        case invalidRoot
        case missingName

        var errorDescription: String? {
            switch self {
            case .invalidRoot:
                "Expected a JSON array or an object containing a services array."
            case .missingName:
                "A service record was missing a name."
            }
        }
    }

    static func parseServicesList(_ data: Data, refreshedAt: Date = Date()) throws -> [BrewService] {
        try serviceDictionaries(from: data).compactMap { dictionary in
            guard let name = string(dictionary, keys: ["name", "formula", "service_name", "serviceName"]) else {
                return nil
            }

            let exitCode = int(dictionary, keys: ["exit_code", "exitCode"])
            let error = string(dictionary, keys: ["error", "message"])
            var status = status(from: dictionary, exitCode: exitCode)
            if status.isStopped == false, let exitCode, exitCode != 0 {
                status = .error
            }
            if status.isError == false, error?.isEmpty == false, exitCode != 0 {
                status = .error
            }

            return BrewService(
                name: name,
                status: status,
                user: string(dictionary, keys: ["user", "username"]),
                file: string(dictionary, keys: ["file", "plist", "path", "service_file", "serviceFile"]),
                pid: int(dictionary, keys: ["pid", "process_id", "processId"]),
                exitCode: exitCode,
                error: error,
                startedAt: date(dictionary, keys: ["started_at", "startedAt"]),
                updatedAt: date(dictionary, keys: ["updated_at", "updatedAt"]),
                isFavorite: false,
                lastRefreshedAt: refreshedAt,
                info: nil
            )
        }
    }

    static func parseServicesInfo(_ data: Data) throws -> [BrewServiceInfo] {
        try serviceDictionaries(from: data).compactMap { dictionary in
            guard let name = string(dictionary, keys: ["name", "formula", "service_name", "serviceName"]) else {
                return nil
            }

            let exitCode = int(dictionary, keys: ["exit_code", "exitCode"])

            return BrewServiceInfo(
                name: name,
                serviceName: string(dictionary, keys: ["service_name", "serviceName", "label"]),
                status: status(from: dictionary, exitCode: exitCode),
                user: string(dictionary, keys: ["user", "username"]),
                file: string(dictionary, keys: ["file", "plist", "path", "service_file", "serviceFile"]),
                pid: int(dictionary, keys: ["pid", "process_id", "processId"]),
                exitCode: exitCode,
                error: string(dictionary, keys: ["error", "message"]),
                startedAt: date(dictionary, keys: ["started_at", "startedAt"]),
                updatedAt: date(dictionary, keys: ["updated_at", "updatedAt"]),
                command: string(dictionary, keys: ["command", "cmd"]),
                workingDirectory: string(dictionary, keys: ["working_dir", "workingDirectory", "working_directory"]),
                rootDirectory: string(dictionary, keys: ["root_dir", "rootDirectory", "root_directory"]),
                logPath: string(dictionary, keys: ["log_path", "logPath", "log"]),
                errorLogPath: string(dictionary, keys: ["error_log_path", "errorLogPath", "error_log"]),
                loaded: bool(dictionary, keys: ["loaded"]),
                running: bool(dictionary, keys: ["running"]),
                rawFields: rawSummary(dictionary)
            )
        }
    }

    private static func serviceDictionaries(from data: Data) throws -> [[String: Any]] {
        let object = try JSONSerialization.jsonObject(with: data)

        if let array = object as? [[String: Any]] {
            return array
        }

        if let dictionary = object as? [String: Any] {
            for key in ["services", "items", "results"] {
                if let array = dictionary[key] as? [[String: Any]] {
                    return array
                }
            }

            if dictionary["name"] != nil || dictionary["service_name"] != nil {
                return [dictionary]
            }
        }

        throw ParseError.invalidRoot
    }

    private static func status(from dictionary: [String: Any], exitCode: Int?) -> BrewServiceStatus {
        if let raw = string(dictionary, keys: ["status", "state"]) {
            return BrewServiceStatus(rawValue: raw)
        }

        if bool(dictionary, keys: ["running"]) == true {
            return .started
        }

        if let pid = int(dictionary, keys: ["pid", "process_id", "processId"]), pid > 0 {
            return .started
        }

        if let exitCode, exitCode != 0 {
            return .error
        }

        if bool(dictionary, keys: ["loaded"]) == false || bool(dictionary, keys: ["running"]) == false {
            return .stopped
        }

        return .unknown("unknown")
    }

    private static func string(_ dictionary: [String: Any], keys: [String]) -> String? {
        for key in keys {
            if let value = dictionary[key] as? String {
                let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    return trimmed
                }
            }

            if let value = dictionary[key] as? NSNumber {
                return value.stringValue
            }
        }

        return nil
    }

    private static func int(_ dictionary: [String: Any], keys: [String]) -> Int? {
        for key in keys {
            if let value = dictionary[key] as? Int {
                return value
            }

            if let value = dictionary[key] as? NSNumber {
                return value.intValue
            }

            if let value = dictionary[key] as? String, let parsed = Int(value) {
                return parsed
            }
        }

        return nil
    }

    private static func bool(_ dictionary: [String: Any], keys: [String]) -> Bool? {
        for key in keys {
            if let value = dictionary[key] as? Bool {
                return value
            }

            if let value = dictionary[key] as? NSNumber {
                return value.boolValue
            }

            if let value = dictionary[key] as? String {
                switch value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
                case "true", "yes", "1":
                    return true
                case "false", "no", "0":
                    return false
                default:
                    break
                }
            }
        }

        return nil
    }

    private static func date(_ dictionary: [String: Any], keys: [String]) -> Date? {
        for key in keys {
            if let seconds = dictionary[key] as? TimeInterval {
                return Date(timeIntervalSince1970: seconds)
            }

            if let value = dictionary[key] as? NSNumber {
                return Date(timeIntervalSince1970: value.doubleValue)
            }

            if let value = dictionary[key] as? String {
                if let parsed = parseDateString(value) {
                    return parsed
                }
            }
        }

        return nil
    }

    private static func rawSummary(_ dictionary: [String: Any]) -> [String: String] {
        dictionary.reduce(into: [:]) { result, pair in
            switch pair.value {
            case let value as String:
                result[pair.key] = value
            case let value as NSNumber:
                result[pair.key] = value.stringValue
            case let value as Bool:
                result[pair.key] = value ? "true" : "false"
            default:
                break
            }
        }
    }

    private static func parseDateString(_ value: String) -> Date? {
        let withFractional = ISO8601DateFormatter()
        withFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = withFractional.date(from: value) {
            return date
        }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)
    }
}
