import Foundation

enum ServiceLogReaderError: LocalizedError, Equatable {
    case missingPath
    case invalidPath(String)
    case fileNotFound(String)
    case notARegularFile(String)
    case unreadable(String)

    var errorDescription: String? {
        switch self {
        case .missingPath:
            "No log path is available for this service."
        case .invalidPath(let path):
            "The log path is invalid: \(path)"
        case .fileNotFound(let path):
            "The log file does not exist: \(path)"
        case .notARegularFile(let path):
            "The log path is not a regular file: \(path)"
        case .unreadable(let path):
            "The log file could not be read: \(path)"
        }
    }
}

struct ServiceLogReader {
    static func readSnapshot(
        serviceName: String,
        path: String?,
        maxLines: Int = 100,
        maxBytes: Int = 262_144
    ) async throws -> ServiceLogSnapshot {
        guard let path, !path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ServiceLogReaderError.missingPath
        }

        return try await Task.detached(priority: .utility) {
            try readSnapshotSync(
                serviceName: serviceName,
                path: path,
                maxLines: maxLines,
                maxBytes: maxBytes
            )
        }.value
    }

    static func tailText(from content: String, maxLines: Int = 100) -> String {
        let lines = content.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        let tail = lines.suffix(maxLines)

        if tail.isEmpty {
            return content.isEmpty ? "(empty log)" : content
        }

        return tail.joined(separator: "\n")
    }

    static func hints(in content: String) -> [ServiceLogHint] {
        let lower = content.lowercased()
        var hints: [ServiceLogHint] = []

        if lower.contains("permission denied") {
            hints.append(ServiceLogHint(
                kind: .permissionDenied,
                title: "Permission denied",
                message: "The service tried to touch a file or socket it could not access.",
                systemImage: "lock.trianglebadge.exclamationmark"
            ))
        }

        if lower.contains("address already in use") {
            hints.append(ServiceLogHint(
                kind: .addressInUse,
                title: "Port already in use",
                message: "Another process is already bound to the requested port.",
                systemImage: "antenna.radiowaves.left.and.right"
            ))
        }

        if lower.contains("cannot bind") || lower.contains("bind: permission denied") {
            hints.append(ServiceLogHint(
                kind: .bindFailure,
                title: "Bind failure",
                message: "The process could not bind to the requested address or port.",
                systemImage: "bolt.horizontal.circle"
            ))
        }

        if lower.contains("config file not found")
            || lower.contains("no such file or directory")
            || lower.contains("configuration file")
        {
            hints.append(ServiceLogHint(
                kind: .configMissing,
                title: "Missing config",
                message: "The service could not find a file or configuration it expected.",
                systemImage: "doc.badge.gearshape"
            ))
        }

        if lower.contains("not found") || lower.contains("no such file or directory") {
            hints.append(ServiceLogHint(
                kind: .missingFile,
                title: "Missing file",
                message: "One of the referenced files or binaries could not be found.",
                systemImage: "doc.text.magnifyingglass"
            ))
        }

        return uniqueHints(hints)
    }

    private static func readSnapshotSync(
        serviceName: String,
        path: String,
        maxLines: Int,
        maxBytes: Int
    ) throws -> ServiceLogSnapshot {
        let trimmedPath = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedPath.hasPrefix("/") else {
            throw ServiceLogReaderError.invalidPath(path)
        }

        let url = URL(fileURLWithPath: trimmedPath)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            throw ServiceLogReaderError.fileNotFound(path)
        }

        guard !isDirectory.boolValue else {
            throw ServiceLogReaderError.notARegularFile(path)
        }

        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            let size = (attributes[.size] as? NSNumber)?.uint64Value ?? 0
            let readLength = min(UInt64(maxBytes), size)
            let start = size > readLength ? size - readLength : 0

            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            try handle.seek(toOffset: start)
            let data = handle.readDataToEndOfFile()
            let content = String(decoding: data, as: UTF8.self)
            let lines = content.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            let tailLines = Array(lines.suffix(maxLines))
            let displayText = tailLines.isEmpty ? (content.isEmpty ? "(empty log)" : content) : tailLines.joined(separator: "\n")

            return ServiceLogSnapshot(
                serviceName: serviceName,
                path: trimmedPath,
                content: displayText,
                lineCount: tailLines.isEmpty ? (content.isEmpty ? 0 : lines.count) : tailLines.count,
                isTruncated: start > 0 || lines.count > maxLines,
                capturedAt: Date(),
                hints: hints(in: displayText)
            )
        } catch let error as ServiceLogReaderError {
            throw error
        } catch {
            throw ServiceLogReaderError.unreadable(path)
        }
    }

    private static func uniqueHints(_ hints: [ServiceLogHint]) -> [ServiceLogHint] {
        var seen = Set<ServiceLogHint.Kind>()
        return hints.filter { seen.insert($0.kind).inserted }
    }
}
