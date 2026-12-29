import SwiftUI

private struct PendingAction: Identifiable {
    let id = UUID()
    var action: BrewServiceAction
    var serviceName: String
    var useSudo: Bool
}

struct DashboardView: View {
    @EnvironmentObject private var store: ServiceStore
    @EnvironmentObject private var packageStore: PackageStore
    @State private var pendingAction: PendingAction?
    @State private var pendingPackageUninstall: BrewPackage?
    @State private var appMode: AppMode = .services
    @State private var hasLoadedPackages = false
    @State private var isSwitching = false

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                AppSidebarHeader(appMode: $appMode, isSwitching: isSwitching)
                Divider()
                if appMode == .services {
                    ServiceFilterView()
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal:   .move(edge: .trailing).combined(with: .opacity)
                        ))
                } else {
                    PackageFilterView()
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal:   .move(edge: .leading).combined(with: .opacity)
                        ))
                }
            }
            .frame(minWidth: 210)
            .onChange(of: appMode) { _, _ in
                isSwitching = true
                // Clear flag after animation completes
                Task {
                    try? await Task.sleep(for: .milliseconds(350))
                    isSwitching = false
                }
            }
        } content: {
            ZStack {
                if appMode == .services {
                    content
                        .searchable(text: $store.searchText, placement: .toolbar, prompt: "Search services")
                        .navigationTitle(store.selectedFilter.title)
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal:   .move(edge: .trailing).combined(with: .opacity)
                        ))
                } else {
                    PackageListView()
                        .searchable(text: $packageStore.searchText, placement: .toolbar, prompt: "Search packages")
                        .navigationTitle(packageStore.selectedFilter.title)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal:   .move(edge: .leading).combined(with: .opacity)
                        ))
                        .onAppear {
                            if !hasLoadedPackages {
                                hasLoadedPackages = true
                                Task { await packageStore.refresh() }
                            }
                        }
                }
            }
            .animation(.easeInOut(duration: 0.25), value: appMode)
        } detail: {
            ZStack {
                if appMode == .services {
                    ServiceDetailView { action in request(action) }
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal:   .move(edge: .trailing).combined(with: .opacity)
                        ))
                } else {
                    PackageDetailView()
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal:   .move(edge: .leading).combined(with: .opacity)
                        ))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: appMode)
        }
        .frame(minWidth: 1100, minHeight: 680)
        .onChange(of: store.pendingUninstallFromContext) { _, service in
            guard service != nil else { return }
            store.pendingUninstallFromContext = nil
            request(.uninstall)
        }
        .toolbar {
            ToolbarItemGroup {
                if appMode == .services {
                    Button {
                        Task { await store.refresh() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .disabled(store.isBusy)
                    .help("Refresh Homebrew services")

                    Button {
                        Task { await store.perform(.cleanup) }
                    } label: {
                        Label("Cleanup", systemImage: BrewServiceAction.cleanup.systemImage)
                    }
                    .disabled(store.isBusy)
                    .help("Run brew services cleanup")

                    Toggle(isOn: $store.autoRefreshEnabled) {
                        Label("Auto Refresh", systemImage: "timer")
                    }
                    .toggleStyle(.button)
                    .help("Refresh every 30 seconds")
                } else {
                    Button {
                        Task { await packageStore.refresh() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .disabled(packageStore.isBusy)
                    .help("Reload installed packages from Homebrew")
                    .keyboardShortcut("r")

                    Button {
                        Task { await packageStore.detectOrphans() }
                    } label: {
                        Label("Detect Orphans", systemImage: "leaf.arrow.triangle.circlepath")
                    }
                    .disabled(packageStore.isBusy)
                    .help("Run brew autoremove --dry-run to find unneeded packages")

                    Button(role: .destructive) {
                        if let pkg = packageStore.selectedPackage {
                            pendingPackageUninstall = pkg
                        }
                    } label: {
                        Label("Uninstall", systemImage: "trash")
                    }
                    .disabled(packageStore.selectedPackage == nil || packageStore.isBusy)
                    .help("Uninstall the selected package")
                }

                Button {
                    AppQuitter.quit()
                } label: {
                    Label("Quit", systemImage: "power")
                }
                .help("Quit BrewDock")
            }
        }
        .alert(item: $store.feedback) { feedback in
            Alert(
                title: Text(feedback.title),
                message: Text(feedback.message),
                dismissButton: .default(Text("OK"))
            )
        }
        .alert(item: $packageStore.feedback) { feedback in
            Alert(
                title: Text(feedback.title),
                message: Text(feedback.message),
                dismissButton: .default(Text("OK"))
            )
        }
        .confirmationDialog(
            pendingPackageUninstall.map { "Uninstall \($0.name)?" }
                ?? packageStore.pendingUninstallFromContext.map { "Uninstall \($0.name)?" }
                ?? "",
            isPresented: Binding(
                get: { pendingPackageUninstall != nil || packageStore.pendingUninstallFromContext != nil },
                set: { if !$0 { pendingPackageUninstall = nil; packageStore.pendingUninstallFromContext = nil } }
            )
        ) {
            let pkg = pendingPackageUninstall ?? packageStore.pendingUninstallFromContext
            if let pkg {
                Button("Uninstall", role: .destructive) {
                    Task { await packageStore.perform(.uninstall, on: pkg) }
                }
                Button("Cancel", role: .cancel) {}
            }
        } message: {
            let pkg = pendingPackageUninstall ?? packageStore.pendingUninstallFromContext
            if let pkg {
                let dependents = packageStore.dependents(for: pkg)
                if dependents.isEmpty {
                    Text("This permanently removes \(pkg.name) (\(pkg.sizeText)) from your system.")
                } else {
                    Text("Uninstalling \(pkg.name) may break: \(dependents.joined(separator: ", ")). Proceed only if you are sure.")
                }
            }
        }
        .confirmationDialog(
            confirmationTitle,
            isPresented: Binding(
                get: { pendingAction != nil },
                set: { isPresented in
                    if !isPresented {
                        pendingAction = nil
                    }
                }
            )
        ) {
            Button(confirmationButtonTitle, role: confirmationRole) {
                if let pendingAction {
                    Task {
                        await store.perform(
                            pendingAction.action,
                            on: pendingAction.serviceName,
                            useSudo: pendingAction.useSudo
                        )
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(confirmationMessage)
        }
    }

    @ViewBuilder
    private var content: some View {
        if store.isRefreshing && store.services.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                Text("Loading Homebrew services")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if store.services.isEmpty {
            ContentUnavailableView(
                "No Homebrew Services",
                systemImage: "tray",
                description: Text("brew services returned an empty list.")
            )
        } else if store.filteredServices.isEmpty {
            ContentUnavailableView(
                "No Matching Services",
                systemImage: "line.3.horizontal.decrease.circle",
                description: Text("No services match the current filter.")
            )
        } else {
            ServiceListView()
        }
    }

    private func request(_ action: BrewServiceAction) {
        guard let serviceName = store.selectedServiceName else {
            return
        }

        if action.requiresConfirmation || store.runActionsWithSudo {
            pendingAction = PendingAction(action: action, serviceName: serviceName, useSudo: store.runActionsWithSudo)
        } else {
            Task { await store.perform(action, on: serviceName) }
        }
    }

    private var confirmationTitle: String {
        guard let pendingAction else { return "Run action?" }
        if pendingAction.useSudo { return "Run \(pendingAction.action.title) with sudo?" }
        switch pendingAction.action {
        case .uninstall: return "Uninstall \(pendingAction.serviceName)?"
        case .kill:      return "Kill \(pendingAction.serviceName)?"
        default:         return "\(pendingAction.action.title) \(pendingAction.serviceName)?"
        }
    }

    private var confirmationButtonTitle: String {
        guard let pendingAction else { return "Run" }
        if pendingAction.useSudo { return "Run with sudo" }
        return pendingAction.action.title
    }

    private var confirmationRole: ButtonRole? {
        guard let pendingAction else { return nil }
        return (pendingAction.action.requiresConfirmation || pendingAction.useSudo) ? .destructive : nil
    }

    private var confirmationMessage: String {
        guard let pendingAction else { return "" }
        if pendingAction.useSudo {
            let arguments = pendingAction.action.arguments(serviceName: pendingAction.serviceName).joined(separator: " ")
            return "BrewDock will run /usr/bin/sudo -n brew \(arguments). It never stores sudo passwords; run sudo -v in Terminal first if authorization is required."
        }
        switch pendingAction.action {
        case .uninstall:
            return "This permanently removes \(pendingAction.serviceName) from your system. Stop the service first if it is running."
        case .kill:
            return "This immediately terminates \(pendingAction.serviceName)."
        default:
            return ""
        }
    }
}

// MARK: - Sidebar Header

private struct AppSidebarHeader: View {
    @Binding var appMode: AppMode
    var isSwitching: Bool
    @AppStorage("appearanceMode") private var appearanceMode = AppearanceMode.system.rawValue

    private var selectedMode: Binding<AppearanceMode> {
        Binding(
            get: { AppearanceMode(rawValue: appearanceMode) ?? .system },
            set: { appearanceMode = $0.rawValue }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                Image(systemName: "cup.and.saucer.fill")
                    .foregroundStyle(BrewDockTheme.accent)
                    .font(.title3)
                Text("BrewDock")
                    .font(.headline)
                Spacer()
                if isSwitching {
                    ProgressView()
                        .controlSize(.mini)
                        .transition(.opacity)
                } else {
                    Text(AppVersion.display)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: isSwitching)
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 6)

            Picker("", selection: $appMode) {
                ForEach(AppMode.allCases) { mode in
                    Label(mode.title, systemImage: mode.systemImage).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 10)
            .padding(.bottom, 6)

            // Appearance mode picker — styled as a segmented-like control
            HStack(spacing: 0) {
                ForEach(AppearanceMode.allCases) { mode in
                    let isSelected = (AppearanceMode(rawValue: appearanceMode) ?? .system) == mode
                    Button {
                        appearanceMode = mode.rawValue
                    } label: {
                        Label(mode.title, systemImage: mode.systemImage)
                            .labelStyle(.titleAndIcon)
                            .font(.caption)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .foregroundStyle(isSelected ? .primary : .secondary)
                    }
                    .buttonStyle(.plain)
                    .background(
                        isSelected
                            ? Color.secondary.opacity(0.2)
                            : Color.clear,
                        in: RoundedRectangle(cornerRadius: 5)
                    )
                    .help("Appearance: \(mode.title)")
                }
            }
            .padding(4)
            .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 7))
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
}
