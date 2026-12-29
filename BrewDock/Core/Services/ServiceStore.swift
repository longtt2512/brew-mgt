import Combine
import Foundation
import SwiftData

struct UserFeedback: Identifiable {
    enum Kind {
        case success
        case error
    }

    let id = UUID()
    var kind: Kind
    var title: String
    var message: String
}

@MainActor
final class ServiceStore: ObservableObject {
    @Published private(set) var services: [BrewService] = []
    @Published private(set) var isRefreshing = false
    @Published private(set) var runningAction: BrewServiceAction?
    @Published private var latestResultsByServiceName: [String: BrewCommandResult] = [:]
    @Published private var diagnosticSnapshotsByKey: [String: ServiceLogSnapshot] = [:]
    @Published private var diagnosticErrorsByKey: [String: String] = [:]
    @Published var selectedFilter: ServiceFilter = .all
    @Published var searchText = ""
    @Published var feedback: UserFeedback?
    @Published var autoRefreshEnabled: Bool {
        didSet {
            settings.autoRefreshEnabled = autoRefreshEnabled
            settings.updatedAt = Date()
            saveContext()
        }
    }
    @Published var refreshIntervalSeconds: Double {
        didSet {
            settings.refreshIntervalSeconds = refreshIntervalSeconds
            settings.updatedAt = Date()
            saveContext()
        }
    }
    @Published var runActionsWithSudo: Bool {
        didSet {
            settings.runActionsWithSudo = runActionsWithSudo
            settings.updatedAt = Date()
            saveContext()
        }
    }
    @Published var selectedServiceName: String? {
        didSet {
            settings.lastSelectedServiceName = selectedServiceName
            settings.updatedAt = Date()
            saveContext()
        }
    }
    @Published var pendingUninstallFromContext: BrewService?

    private let modelContext: ModelContext
    private let client: any HomebrewClient
    private let actionExecutor: ServiceActionExecutor
    private let coordinator = RefreshCoordinator()
    private var settings: AppSettings

    init(
        modelContext: ModelContext,
        client: any HomebrewClient = DefaultHomebrewClient()
    ) {
        self.modelContext = modelContext
        self.client = client
        self.actionExecutor = ServiceActionExecutor(client: client)

        let loadedSettings = Self.loadSettings(in: modelContext)
        self.settings = loadedSettings
        self.autoRefreshEnabled = loadedSettings.autoRefreshEnabled
        self.refreshIntervalSeconds = loadedSettings.refreshIntervalSeconds
        self.runActionsWithSudo = loadedSettings.runActionsWithSudo
        self.selectedServiceName = loadedSettings.lastSelectedServiceName
    }

    var selectedService: BrewService? {
        guard let selectedServiceName else {
            return nil
        }

        return services.first { $0.name == selectedServiceName }
    }

    var filteredServices: [BrewService] {
        let filtered = services.filter { service in
            switch selectedFilter {
            case .all:
                true
            case .running:
                service.status.isRunning
            case .stopped:
                service.status.isStopped
            case .error:
                service.status.isError
            case .favorites:
                service.isFavorite
            }
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            return filtered
        }

        return filtered.filter { service in
            service.name.localizedCaseInsensitiveContains(query)
                || service.userText.localizedCaseInsensitiveContains(query)
                || service.fileText.localizedCaseInsensitiveContains(query)
        }
    }

    var favoriteServices: [BrewService] {
        services.filter(\.isFavorite)
    }

    var lastRefreshDate: Date? {
        services.compactMap(\.lastRefreshedAt).max()
    }

    var isBusy: Bool {
        isRefreshing || runningAction != nil || coordinator.isBusy
    }

    func count(for filter: ServiceFilter) -> Int {
        switch filter {
        case .all:
            services.count
        case .running:
            services.filter { $0.status.isRunning }.count
        case .stopped:
            services.filter { $0.status.isStopped }.count
        case .error:
            services.filter { $0.status.isError }.count
        case .favorites:
            services.filter(\.isFavorite).count
        }
    }

    func refresh(silent: Bool = false) async {
        guard !isRefreshing else {
            return
        }

        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let refreshedServices = try await coordinator.run {
                try await loadServices()
            }
            services = refreshedServices
            keepSelectionValid()
        } catch BrewCommandError.busy {
            if !silent {
                feedback = UserFeedback(kind: .error, title: "Busy", message: BrewCommandError.busy.localizedDescription)
            }
        } catch {
            if !silent {
                feedback = UserFeedback(kind: .error, title: "Refresh Failed", message: userMessage(for: error))
            }
        }
    }

    func autoRefreshLoop() async {
        while !Task.isCancelled {
            let interval = max(refreshIntervalSeconds, 5)
            let nanoseconds = UInt64(interval * 1_000_000_000)
            try? await Task.sleep(nanoseconds: nanoseconds)

            guard autoRefreshEnabled, !Task.isCancelled else {
                continue
            }

            await refresh(silent: true)
        }
    }

    func toggleFavorite(_ service: BrewService) {
        let newValue = !service.isFavorite
        let preference = preference(for: service.name) ?? ServicePreference(serviceName: service.name)
        preference.isFavorite = newValue
        preference.updatedAt = Date()

        if preference.modelContext == nil {
            modelContext.insert(preference)
        }

        if let index = services.firstIndex(where: { $0.name == service.name }) {
            services[index].isFavorite = newValue
        }

        saveContext()
    }

    func perform(_ action: BrewServiceAction, on serviceName: String? = nil, useSudo: Bool? = nil) async {
        let targetName = normalizedServiceName(serviceName ?? selectedServiceName)
        // upgrade/uninstall are plain brew commands — never run with sudo
        let executionMode: BrewExecutionMode = (action == .upgrade || action == .uninstall)
            ? .user
            : ((useSudo ?? runActionsWithSudo) ? .sudo : .user)

        if action.requiresServiceName, targetName == nil {
            feedback = UserFeedback(kind: .error, title: "No Service Selected", message: "Select a Homebrew service first.")
            return
        }

        // Root-owned check only applies to service lifecycle actions, not upgrade/uninstall
        if executionMode == .user,
           action != .upgrade, action != .uninstall,
           action.requiresServiceName,
           let targetName,
           isRootOwnedService(targetName) {
            feedback = UserFeedback(
                kind: .error,
                title: "Sudo Required",
                message: BrewCommandError.rootUnsupportedMessage
            )
            return
        }

        let executableAction = actionToExecute(for: action, serviceName: targetName)
        runningAction = action
        defer { runningAction = nil }

        do {
            let result = try await coordinator.run {
                if action == .cleanup {
                    return try await actionExecutor.cleanup()
                }

                guard let targetName else {
                    throw BrewCommandError.processFailed(message: "A service name is required.")
                }

                return try await actionExecutor.execute(executableAction, serviceName: targetName, mode: executionMode)
            }

            recordHistory(action: executableAction, serviceName: targetName ?? "brew services cleanup", result: result)
            rememberLatestResult(result, serviceName: targetName)
            await refresh(silent: true)

            if let feedback = postActionFeedback(for: action, executed: executableAction, serviceName: targetName, mode: executionMode) {
                self.feedback = feedback
            } else {
                feedback = UserFeedback(
                    kind: .success,
                    title: "\(action.title) Complete",
                    message: successMessage(for: action, executed: executableAction, serviceName: targetName)
                )
            }
        } catch {
            let message = failureMessage(for: action, executed: executableAction, serviceName: targetName, error: error)
            recordHistory(
                action: executableAction,
                serviceName: targetName ?? "brew services cleanup",
                result: commandResult(from: error),
                errorMessage: message
            )
            rememberLatestResult(commandResult(from: error), serviceName: targetName)
            feedback = UserFeedback(kind: .error, title: "\(action.title) Failed", message: message)
            await refresh(silent: true)
        }
    }

    private func normalizedServiceName(_ serviceName: String?) -> String? {
        let trimmed = serviceName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    private func actionToExecute(for action: BrewServiceAction, serviceName: String?) -> BrewServiceAction {
        guard action == .start,
              let serviceName,
              services.first(where: { $0.name == serviceName })?.needsRestartForStartRecovery == true else {
            return action
        }

        return .restart
    }

    private func successMessage(for requested: BrewServiceAction, executed: BrewServiceAction, serviceName: String?) -> String {
        if requested == .cleanup { return "Homebrew services cleanup finished." }
        let name = serviceName ?? "service"
        if requested != executed { return "\(name) was already loaded in an error state, so BrewDock used Restart to recover it." }
        switch requested {
        case .upgrade:   return "\(name) upgraded to the latest version."
        case .uninstall: return "\(name) has been uninstalled."
        default:         return "\(requested.title) completed for \(name)."
        }
    }

    private func postActionFeedback(
        for requested: BrewServiceAction,
        executed: BrewServiceAction,
        serviceName: String?,
        mode: BrewExecutionMode
    ) -> UserFeedback? {
        guard requested != .cleanup,
              let serviceName,
              let service = services.first(where: { $0.name == serviceName }),
              service.status.isError else {
            return nil
        }

        let logPath = service.info?.errorLogPath ?? service.info?.logPath
        let recoveryNote = requested == executed
            ? ""
            : " BrewDock used \(executed.title) because the service was already loaded."
        let logNote = logPath.map { " Check log: \($0)." } ?? " Check the service log for the process error."
        let permissionGuidance = mode == .sudo
            ? BrewCommandError.sudoPermissionDeniedLogGuidance
            : BrewCommandError.permissionDeniedLogGuidance

        return UserFeedback(
            kind: .error,
            title: "Service Still Error",
            message: "\(requested.title) command completed, but \(serviceName) still reports Error after refresh.\(recoveryNote)\(logNote) \(permissionGuidance)"
        )
    }

    private func failureMessage(
        for requested: BrewServiceAction,
        executed: BrewServiceAction,
        serviceName: String?,
        error: Error
    ) -> String {
        let message = userMessage(for: error)
        guard requested != executed, let serviceName else {
            return message
        }

        return "\(serviceName) was already loaded in an error state, so BrewDock used \(executed.title). \(message)"
    }

    func latestResult(for serviceName: String?) -> BrewCommandResult? {
        guard let serviceName else {
            return nil
        }

        return latestResultsByServiceName[serviceName]
    }

    func history(for serviceName: String?) -> [ActionHistory] {
        guard let serviceName else {
            return []
        }

        let descriptor = FetchDescriptor<ActionHistory>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let histories = (try? modelContext.fetch(descriptor)) ?? []
        return histories
            .filter { $0.serviceName == serviceName }
            .prefix(25)
            .map { $0 }
    }

    func diagnosticLogPath(for service: BrewService) -> String? {
        let path = service.info?.errorLogPath ?? service.info?.logPath
        let trimmed = path?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    func diagnosticSnapshot(for service: BrewService) -> ServiceLogSnapshot? {
        guard let path = diagnosticLogPath(for: service) else {
            return nil
        }

        return diagnosticSnapshotsByKey[diagnosticKey(serviceName: service.name, path: path)]
    }

    func diagnosticError(for service: BrewService) -> String? {
        guard let path = diagnosticLogPath(for: service) else {
            return nil
        }

        return diagnosticErrorsByKey[diagnosticKey(serviceName: service.name, path: path)]
    }

    func loadDiagnostics(for service: BrewService) async {
        guard let path = diagnosticLogPath(for: service) else {
            feedback = UserFeedback(kind: .error, title: "No Log Path", message: ServiceLogReaderError.missingPath.localizedDescription)
            return
        }

        let key = diagnosticKey(serviceName: service.name, path: path)

        do {
            let snapshot = try await coordinator.run {
                try await ServiceLogReader.readSnapshot(serviceName: service.name, path: path)
            }

            diagnosticSnapshotsByKey[key] = snapshot
            diagnosticErrorsByKey[key] = nil
        } catch BrewCommandError.busy {
            feedback = UserFeedback(kind: .error, title: "Busy", message: BrewCommandError.busy.localizedDescription)
        } catch {
            let message = userMessage(for: error)
            diagnosticErrorsByKey[key] = message
            feedback = UserFeedback(kind: .error, title: "Log Unavailable", message: message)
        }
    }

    private func loadServices() async throws -> [BrewService] {
        let list = try await client.listServices()
        let info = try await client.servicesInfo()
        let favoriteNames = Set(preferences().filter(\.isFavorite).map(\.serviceName))
        let infoByName = Dictionary(uniqueKeysWithValues: info.map { ($0.name, $0) })
        let refreshedAt = Date()

        var seen = Set<String>()
        var merged = list.map { service in
            var service = service
            service.isFavorite = favoriteNames.contains(service.name)
            service.lastRefreshedAt = service.lastRefreshedAt ?? refreshedAt
            seen.insert(service.name)

            if let info = infoByName[service.name] {
                service = service.applying(info: info)
            }

            return service
        }

        for info in info where !seen.contains(info.name) {
            merged.append(BrewService(
                name: info.name,
                status: info.status ?? .unknown("unknown"),
                user: info.user,
                file: info.file,
                pid: info.pid,
                exitCode: info.exitCode,
                error: info.error,
                startedAt: info.startedAt,
                updatedAt: info.updatedAt,
                isFavorite: favoriteNames.contains(info.name),
                lastRefreshedAt: refreshedAt,
                info: info
            ))
        }

        return merged.sorted { lhs, rhs in
            lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    private func keepSelectionValid() {
        if let selectedServiceName, services.contains(where: { $0.name == selectedServiceName }) {
            return
        }

        selectedServiceName = services.first?.name
    }

    private func isRootOwnedService(_ serviceName: String) -> Bool {
        services.first { $0.name == serviceName }?.user?.lowercased() == "root"
    }

    private func preferences() -> [ServicePreference] {
        let descriptor = FetchDescriptor<ServicePreference>()
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    private func preference(for serviceName: String) -> ServicePreference? {
        preferences().first { $0.serviceName == serviceName }
    }

    private static func loadSettings(in modelContext: ModelContext) -> AppSettings {
        let descriptor = FetchDescriptor<AppSettings>()
        if let settings = try? modelContext.fetch(descriptor).first {
            return settings
        }

        let settings = AppSettings()
        modelContext.insert(settings)
        try? modelContext.save()
        return settings
    }

    private func recordHistory(
        action: BrewServiceAction,
        serviceName: String,
        result: BrewCommandResult?,
        errorMessage: String? = nil
    ) {
        let history = ActionHistory(
            serviceName: serviceName,
            action: action,
            succeeded: result?.succeeded ?? false,
            exitCode: result?.exitCode ?? -1,
            stdout: result?.stdout ?? "",
            stderr: result?.stderr ?? "",
            commandLine: result?.displayLine ?? fallbackCommandLine(action: action, serviceName: serviceName),
            errorMessage: errorMessage
        )
        modelContext.insert(history)
        saveContext()
    }

    private func fallbackCommandLine(action: BrewServiceAction, serviceName: String) -> String {
        let arguments = action.requiresServiceName
            ? action.arguments(serviceName: serviceName)
            : action.arguments()
        return (["brew"] + arguments).joined(separator: " ")
    }

    private func rememberLatestResult(_ result: BrewCommandResult?, serviceName: String?) {
        guard let result, let serviceName else {
            return
        }

        latestResultsByServiceName[serviceName] = result
    }

    private func diagnosticKey(serviceName: String, path: String) -> String {
        "\(serviceName)|\(path)"
    }

    private func commandResult(from error: Error) -> BrewCommandResult? {
        guard case BrewCommandError.commandFailed(let result) = error else {
            return nil
        }
        return result
    }

    private func userMessage(for error: Error) -> String {
        if let localizedError = error as? LocalizedError,
           let description = localizedError.errorDescription {
            return description
        }

        return error.localizedDescription
    }

    private func saveContext() {
        do {
            try modelContext.save()
        } catch {
            feedback = UserFeedback(kind: .error, title: "Storage Error", message: error.localizedDescription)
        }
    }
}
