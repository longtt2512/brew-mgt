import SwiftUI

private struct PendingPackageAction: Identifiable {
    let id = UUID()
    var action: PackageAction
    var package: BrewPackage
}

struct PackageDetailView: View {
    @EnvironmentObject private var store: PackageStore
    @State private var pendingAction: PendingPackageAction?

    var body: some View {
        if let package = store.selectedPackage {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    headerPanel(for: package)
                    versionPanel(for: package)
                    actionsPanel(for: package)
                    if !package.dependencies.isEmpty {
                        dependenciesPanel(for: package)
                    }
                    let dependents = store.dependents(for: package)
                    if !dependents.isEmpty {
                        dependentsWarningPanel(dependents: dependents, package: package)
                    }
                    if store.isOrphan(package) {
                        orphanPanel(for: package)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(nsColor: .windowBackgroundColor))
            .navigationTitle(package.name)
            .onAppear {
                Task { await store.loadDependents(for: package) }
            }
            .onChange(of: store.selectedPackageName) { _, _ in
                if let pkg = store.selectedPackage {
                    Task { await store.loadDependents(for: pkg) }
                }
            }
            .confirmationDialog(
                confirmationTitle,
                isPresented: Binding(
                    get: { pendingAction != nil },
                    set: { if !$0 { pendingAction = nil } }
                )
            ) {
                if let pending = pendingAction {
                    Button(
                        pending.action.title,
                        role: pending.action.requiresConfirmation ? .destructive : nil
                    ) {
                        Task { await store.perform(pending.action, on: pending.package) }
                    }
                    Button("Cancel", role: .cancel) {}
                }
            } message: {
                Text(confirmationMessage)
            }
        } else {
            ContentUnavailableView(
                "No Package Selected",
                systemImage: "shippingbox",
                description: Text("Select a package to inspect details and manage it.")
            )
        }
    }

    private var confirmationTitle: String {
        guard let pending = pendingAction else { return "" }
        return "\(pending.action.title) \(pending.package.name)?"
    }

    private var confirmationMessage: String {
        guard let pending = pendingAction else { return "" }
        if pending.action == .uninstall {
            let dependents = store.dependents(for: pending.package)
            if dependents.isEmpty {
                return "This permanently removes \(pending.package.name) from your system."
            }
            return "Uninstalling \(pending.package.name) may break: \(dependents.joined(separator: ", ")). Proceed only if you are sure."
        }
        return ""
    }

    private func headerPanel(for package: BrewPackage) -> some View {
        InspectorPanel {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: package.kind == .cask ? "app.badge.fill" : "terminal")
                    .font(.title2)
                    .foregroundStyle(package.kind == .cask ? Color.purple : BrewDockTheme.accent)
                    .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 7) {
                    Text(package.name)
                        .font(.title2).fontWeight(.semibold)
                        .textSelection(.enabled)

                    HStack(spacing: 8) {
                        PackageStatusBadge(package: package)
                        Label(package.kind == .cask ? "Cask" : "Formula",
                              systemImage: package.kind == .cask ? "app.badge" : "terminal")
                            .font(.caption).foregroundStyle(.secondary)
                        if package.installedAsDependency {
                            Label("Dependency", systemImage: "link")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer(minLength: 8)
                if store.isBusy { ProgressView().controlSize(.small) }
            }
        }
    }

    private func versionPanel(for package: BrewPackage) -> some View {
        InspectorPanel("Version") {
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                GridRow {
                    Text("Installed").foregroundStyle(.secondary).frame(width: 98, alignment: .leading)
                    Text(package.displayVersion).font(.system(.body, design: .monospaced))
                }
                if let latest = package.latestVersion {
                    GridRow {
                        Text("Available").foregroundStyle(.secondary).frame(width: 98, alignment: .leading)
                        Text(latest).font(.system(.body, design: .monospaced)).foregroundStyle(.orange)
                    }
                }
                GridRow {
                    Text("Disk Size").foregroundStyle(.secondary).frame(width: 98, alignment: .leading)
                    Text(package.sizeText)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(package.sortableSize > 100_000_000 ? .orange : .primary)
                }
                if let path = package.installedPath {
                    GridRow {
                        Text("Path").foregroundStyle(.secondary).frame(width: 98, alignment: .leading)
                        Text(path)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .truncationMode(.middle)
                            .textSelection(.enabled)
                    }
                }
                if package.isPinned {
                    GridRow {
                        Text("Pinned").foregroundStyle(.secondary).frame(width: 98, alignment: .leading)
                        Label("Will not be upgraded automatically", systemImage: "pin.fill")
                            .font(.caption).foregroundStyle(.blue)
                    }
                }
            }
        }
    }

    private func actionsPanel(for package: BrewPackage) -> some View {
        InspectorPanel("Actions") {
            HStack(spacing: 8) {
                if package.isOutdated, !package.isPinned {
                    Button {
                        pendingAction = PendingPackageAction(action: .upgrade, package: package)
                    } label: {
                        Label("Upgrade", systemImage: "arrow.up.circle")
                    }
                }

                if package.kind == .formula {
                    if package.isPinned {
                        Button {
                            Task { await store.perform(.unpin, on: package) }
                        } label: {
                            Label("Unpin", systemImage: "pin.slash")
                        }
                    } else {
                        Button {
                            Task { await store.perform(.pin, on: package) }
                        } label: {
                            Label("Pin", systemImage: "pin")
                        }
                    }
                }

                Spacer(minLength: 4)

                Button(role: .destructive) {
                    pendingAction = PendingPackageAction(action: .uninstall, package: package)
                } label: {
                    Label("Uninstall", systemImage: "trash")
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)
            .disabled(store.isBusy)
        }
    }

    private func dependenciesPanel(for package: BrewPackage) -> some View {
        InspectorPanel("Dependencies (\(package.dependencies.count))") {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(package.dependencies, id: \.self) { dep in
                    HStack(spacing: 8) {
                        Image(systemName: "link")
                            .foregroundStyle(.secondary)
                            .frame(width: 16)
                        Text(dep)
                            .font(.system(.callout, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
            }
        }
    }

    private func dependentsWarningPanel(dependents: [String], package: BrewPackage) -> some View {
        InspectorPanel {
            Label("Used by other packages", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.orange)

            Text("\(package.name) is a dependency of: \(dependents.joined(separator: ", ")). Uninstalling it may break those packages.")
                .font(.callout)
                .textSelection(.enabled)
        }
    }

    private func orphanPanel(for package: BrewPackage) -> some View {
        InspectorPanel {
            Label("Unneeded package", systemImage: "leaf.arrow.triangle.circlepath")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text("Homebrew's autoremove considers \(package.name) unneeded — no other installed package depends on it. It can be safely uninstalled.")
                .font(.callout)
        }
    }
}
