import Foundation

@MainActor
final class PackageStore: ObservableObject {
    @Published private(set) var packages: [BrewPackage] = []
    @Published private(set) var orphanNames: Set<String> = []
    @Published private(set) var orphanScanCompleted = false
    @Published private(set) var dependentsByName: [String: [String]] = [:]
    @Published private(set) var isLoading = false
    @Published private(set) var runningAction: PackageAction?
    @Published var selectedFilter: PackageFilter = .all
    @Published var searchText = ""
    @Published var selectedPackageName: String?
    @Published var feedback: UserFeedback?
    @Published var pendingUninstallFromContext: BrewPackage?

    private let client: any HomebrewPackageClient
    private let coordinator = RefreshCoordinator()

    init(client: any HomebrewPackageClient = DefaultHomebrewPackageClient()) {
        self.client = client
    }

    var selectedPackage: BrewPackage? {
        guard let selectedPackageName else { return nil }
        return packages.first { $0.id == selectedPackageName }
    }

    var isBusy: Bool {
        isLoading || runningAction != nil || coordinator.isBusy
    }

    var filteredPackages: [BrewPackage] {
        let base: [BrewPackage]
        switch selectedFilter {
        case .all:      base = packages
        case .formulae: base = packages.filter { $0.kind == .formula }
        case .casks:    base = packages.filter { $0.kind == .cask }
        case .outdated: base = packages.filter(\.isOutdated)
        case .pinned:   base = packages.filter(\.isPinned)
        case .orphans:  base = packages.filter { orphanNames.contains($0.name) }
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return base }
        return base.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    func count(for filter: PackageFilter) -> Int {
        switch filter {
        case .all:      packages.count
        case .formulae: packages.filter { $0.kind == .formula }.count
        case .casks:    packages.filter { $0.kind == .cask }.count
        case .outdated: packages.filter(\.isOutdated).count
        case .pinned:   packages.filter(\.isPinned).count
        case .orphans:  packages.filter { orphanNames.contains($0.name) }.count
        }
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            var loaded: [BrewPackage] = []
            loaded += try await coordinator.run { try await client.listInstalledFormulae() }
            loaded += (try? await client.listInstalledCasks()) ?? []

            packages = loaded.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            keepSelectionValid()
        } catch BrewCommandError.busy {
            feedback = UserFeedback(kind: .error, title: "Busy", message: BrewCommandError.busy.localizedDescription)
        } catch {
            feedback = UserFeedback(kind: .error, title: "Load Failed", message: userMessage(for: error))
        }
    }

    func detectOrphans() async {
        do {
            let names = try await coordinator.run { try await client.detectOrphans() }
            orphanNames = Set(names)
            orphanScanCompleted = true
            if orphanNames.isEmpty {
                feedback = UserFeedback(kind: .success, title: "No Orphans", message: "Homebrew found no unneeded packages to autoremove.")
            } else {
                let sorted = orphanNames.sorted()
                feedback = UserFeedback(
                    kind: .success,
                    title: "\(orphanNames.count) Orphan\(orphanNames.count == 1 ? "" : "s") Detected",
                    message: "Unneeded packages that can be safely removed: \(sorted.joined(separator: ", "))."
                )
            }
        } catch {
            feedback = UserFeedback(kind: .error, title: "Detection Failed", message: userMessage(for: error))
        }
    }

    func loadDependents(for package: BrewPackage) async {
        guard package.kind == .formula, dependentsByName[package.name] == nil else { return }
        dependentsByName[package.name] = (try? await client.dependents(of: package.name)) ?? []
    }

    func perform(_ action: PackageAction, on package: BrewPackage) async {
        runningAction = action
        defer { runningAction = nil }

        do {
            _ = try await coordinator.run { try await client.perform(action, on: package) }
            dependentsByName.removeValue(forKey: package.name)
            await refresh()
            feedback = UserFeedback(
                kind: .success,
                title: "\(action.title) Complete",
                message: successMessage(for: action, package: package)
            )
        } catch BrewCommandError.busy {
            feedback = UserFeedback(kind: .error, title: "Busy", message: BrewCommandError.busy.localizedDescription)
        } catch {
            feedback = UserFeedback(kind: .error, title: "\(action.title) Failed", message: userMessage(for: error))
        }
    }

    func dependents(for package: BrewPackage) -> [String] {
        dependentsByName[package.name] ?? []
    }

    func isOrphan(_ package: BrewPackage) -> Bool {
        orphanNames.contains(package.name)
    }

    private func keepSelectionValid() {
        if let selectedPackageName, packages.contains(where: { $0.id == selectedPackageName }) {
            return
        }
        selectedPackageName = filteredPackages.first?.id ?? packages.first?.id
    }

    private func successMessage(for action: PackageAction, package: BrewPackage) -> String {
        switch action {
        case .upgrade:   "\(package.name) upgraded successfully."
        case .uninstall: "\(package.name) has been uninstalled."
        case .pin:       "\(package.name) is now pinned and will not be upgraded automatically."
        case .unpin:     "\(package.name) is unpinned and can be upgraded again."
        }
    }

    private func userMessage(for error: Error) -> String {
        if let localizedError = error as? LocalizedError,
           let description = localizedError.errorDescription {
            return description
        }
        return error.localizedDescription
    }
}
