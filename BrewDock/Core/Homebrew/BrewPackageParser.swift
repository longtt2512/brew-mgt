import Foundation

enum BrewPackageParser {
    struct OutdatedInfo: Sendable {
        var outdatedNames: Set<String>
        var latestVersionByName: [String: String]

        init() {
            outdatedNames = []
            latestVersionByName = [:]
        }
    }

    static func parseInstalledFormulae(
        _ data: Data,
        outdatedInfo: OutdatedInfo = OutdatedInfo()
    ) throws -> [BrewPackage] {
        let response = try JSONDecoder().decode(BrewInfoV2Response.self, from: data)
        return response.formulae.compactMap { record in
            guard !record.name.isEmpty else { return nil }
            let installed = record.installed.first
            let installedVersion = installed?.version ?? record.versions.stable
            guard !installedVersion.isEmpty else { return nil }

            let isOutdated = record.outdated || outdatedInfo.outdatedNames.contains(record.name)
            let latestVersion: String?
            if let overrideLatest = outdatedInfo.latestVersionByName[record.name] {
                latestVersion = overrideLatest
            } else if record.outdated, !record.versions.stable.isEmpty {
                latestVersion = record.versions.stable
            } else {
                latestVersion = nil
            }

            return BrewPackage(
                name: record.name,
                kind: .formula,
                installedVersion: installedVersion,
                latestVersion: latestVersion,
                isOutdated: isOutdated,
                isPinned: record.pinned,
                isInstalled: true,
                installedAsDependency: installed?.installedAsDependency ?? false,
                dependents: [],
                dependencies: record.dependencies,
                installedPath: nil,
                installedSizeBytes: nil
            )
        }
    }

    static func parseCaskList(
        _ text: String,
        outdatedInfo: OutdatedInfo = OutdatedInfo()
    ) -> [BrewPackage] {
        text.components(separatedBy: "\n").compactMap { line in
            let parts = line.trimmingCharacters(in: .whitespaces)
                .components(separatedBy: .whitespaces)
                .filter { !$0.isEmpty }
            guard let name = parts.first, !name.isEmpty else { return nil }
            let rawVersion = parts.count > 1 ? parts[1] : ""
            let version = rawVersion.components(separatedBy: ",").last ?? rawVersion

            return BrewPackage(
                name: name,
                kind: .cask,
                installedVersion: version,
                latestVersion: outdatedInfo.latestVersionByName[name],
                isOutdated: outdatedInfo.outdatedNames.contains(name),
                isPinned: false,
                isInstalled: true,
                installedAsDependency: false,
                dependents: [],
                dependencies: [],
                installedPath: nil,
                installedSizeBytes: nil
            )
        }
    }

    static func parseOutdated(_ data: Data) throws -> OutdatedInfo {
        let response = try JSONDecoder().decode(OutdatedResponse.self, from: data)
        var info = OutdatedInfo()
        for f in response.formulae where !f.name.isEmpty {
            info.outdatedNames.insert(f.name)
            if !f.currentVersion.isEmpty { info.latestVersionByName[f.name] = f.currentVersion }
        }
        for c in response.casks where !c.name.isEmpty {
            info.outdatedNames.insert(c.name)
            if !c.currentVersion.isEmpty { info.latestVersionByName[c.name] = c.currentVersion }
        }
        return info
    }

    static func parseDependents(_ text: String) -> [String] {
        text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    static func parseOrphans(_ text: String) -> [String] {
        guard !text.isEmpty else { return [] }
        guard !text.localizedCaseInsensitiveContains("nothing to autoremove") else { return [] }
        var collecting = false
        var orphans: [String] = []
        for line in text.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("==>") {
                if collecting { break }
                collecting = trimmed.hasSuffix(":")
                    || trimmed.localizedCaseInsensitiveContains("autoremove")
                continue
            }
            if collecting, !trimmed.isEmpty, !trimmed.hasPrefix("Warning") {
                orphans.append(trimmed)
            }
        }
        return orphans
    }
}

// MARK: - Private Decodable types

private struct BrewInfoV2Response: Decodable {
    var formulae: [FormulaRecord]
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        formulae = (try? c.decode([FormulaRecord].self, forKey: .formulae)) ?? []
    }
    enum CodingKeys: String, CodingKey { case formulae }
}

private struct FormulaRecord: Decodable {
    var name: String
    var versions: Versions
    var installed: [InstalledRecord]
    var pinned: Bool
    var outdated: Bool
    var dependencies: [String]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name         = (try? c.decode(String.self,          forKey: .name))         ?? ""
        versions     = (try? c.decode(Versions.self,        forKey: .versions))     ?? Versions()
        installed    = (try? c.decode([InstalledRecord].self, forKey: .installed))  ?? []
        pinned       = (try? c.decode(Bool.self,            forKey: .pinned))       ?? false
        outdated     = (try? c.decode(Bool.self,            forKey: .outdated))     ?? false
        dependencies = (try? c.decode([String].self,        forKey: .dependencies)) ?? []
    }
    enum CodingKeys: String, CodingKey { case name, versions, installed, pinned, outdated, dependencies }

    struct Versions: Decodable {
        var stable: String
        init() { stable = "" }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            stable = (try? c.decode(String.self, forKey: .stable)) ?? ""
        }
        enum CodingKeys: String, CodingKey { case stable }
    }

    struct InstalledRecord: Decodable {
        var version: String
        var installedAsDependency: Bool
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            version              = (try? c.decode(String.self, forKey: .version))              ?? ""
            installedAsDependency = (try? c.decode(Bool.self,  forKey: .installedAsDependency)) ?? false
        }
        enum CodingKeys: String, CodingKey {
            case version
            case installedAsDependency = "installed_as_dependency"
        }
    }
}

private struct OutdatedResponse: Decodable {
    var formulae: [OutdatedRecord]
    var casks: [OutdatedRecord]
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        formulae = (try? c.decode([OutdatedRecord].self, forKey: .formulae)) ?? []
        casks    = (try? c.decode([OutdatedRecord].self, forKey: .casks))    ?? []
    }
    enum CodingKeys: String, CodingKey { case formulae, casks }

    struct OutdatedRecord: Decodable {
        var name: String
        var currentVersion: String
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            name           = (try? c.decode(String.self, forKey: .name))           ?? ""
            currentVersion = (try? c.decode(String.self, forKey: .currentVersion)) ?? ""
        }
        enum CodingKeys: String, CodingKey {
            case name
            case currentVersion = "current_version"
        }
    }
}
