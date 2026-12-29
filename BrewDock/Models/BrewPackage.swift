import Foundation

/// A Homebrew formula or cask installed on this machine.
struct BrewPackage: Identifiable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case formula
        case cask
    }

    var id: String { "\(kind.rawValue)/\(name)" }

    var name: String
    var kind: Kind
    var installedVersion: String
    var latestVersion: String?
    var isOutdated: Bool
    var isPinned: Bool
    /// Whether the user installed this explicitly (vs auto-installed as a dependency).
    var isInstalled: Bool
    var installedAsDependency: Bool
    /// Packages that depend on this one (from `brew uses --installed`).
    var dependents: [String]
    /// Packages this one depends on.
    var dependencies: [String]
    var installedPath: String?
    var installedSizeBytes: Int?

    var displayVersion: String {
        installedVersion.isEmpty ? "unknown" : installedVersion
    }

    var latestVersionText: String {
        latestVersion ?? "-"
    }

    var sizeText: String {
        guard let bytes = installedSizeBytes, bytes > 0 else { return "-" }
        let mb = Double(bytes) / 1_048_576
        if mb >= 1 {
            return String(format: "%.1f MB", mb)
        }
        let kb = Double(bytes) / 1024
        return String(format: "%.0f KB", kb)
    }

    var canSafelyUninstall: Bool {
        dependents.isEmpty
    }

    /// Non-optional sort key for Table column sorting (0 when size unknown).
    var sortableSize: Int { installedSizeBytes ?? 0 }
}
