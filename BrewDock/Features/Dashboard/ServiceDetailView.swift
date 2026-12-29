import SwiftUI

struct ServiceDetailView: View {
    @EnvironmentObject private var store: ServiceStore
    var onAction: (BrewServiceAction) -> Void

    var body: some View {
        if let service = store.selectedService {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header(for: service)

                    InspectorPanel("Actions") {
                        VStack(alignment: .leading, spacing: 10) {
                            ServiceActionButtons(
                                service: service,
                                isBusy: store.isBusy,
                                runningAction: store.runningAction,
                                usesSudo: store.runActionsWithSudo,
                                onAction: onAction
                            )

                            Toggle(isOn: $store.runActionsWithSudo) {
                                Label("Run actions with sudo", systemImage: "lock.shield")
                            }
                            .toggleStyle(.checkbox)
                            .disabled(store.isBusy)
                            .help("Run service actions through /usr/bin/sudo -n without storing passwords")

                            if store.runActionsWithSudo {
                                Label(BrewCommandError.sudoAuthRequiredMessage, systemImage: "info.circle")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Divider()

                            HStack(spacing: 8) {
                                Button {
                                    onAction(.upgrade)
                                } label: {
                                    Label("Upgrade", systemImage: "arrow.up.circle")
                                }
                                .help("Upgrade \(service.name) to the latest available version")

                                Spacer(minLength: 4)

                                Button(role: .destructive) {
                                    onAction(.uninstall)
                                } label: {
                                    Label("Uninstall", systemImage: "trash")
                                }
                                .help("Permanently remove \(service.name) from this Mac")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.regular)
                            .disabled(store.isBusy)
                        }
                    }

                    InspectorPanel("Service Details") {
                        detailGrid(for: service)
                    }

                    ServiceDiagnosticsView(service: service)

                    if service.status.isError {
                        serviceErrorPanel(for: service)
                    }

                    CommandOutputView(result: store.latestResult(for: service.name))

                    historySection(for: service)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color(nsColor: .windowBackgroundColor))
            .navigationTitle(service.name)
        } else {
            ContentUnavailableView(
                "No Service Selected",
                systemImage: "wrench.and.screwdriver",
                description: Text("Select a service to inspect details.")
            )
        }
    }

    private func header(for service: BrewService) -> some View {
        InspectorPanel {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: BrewDockTheme.symbol(for: service.status))
                    .font(.title2)
                    .foregroundStyle(BrewDockTheme.color(for: service.status))
                    .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 7) {
                    Text(service.name)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .lineLimit(2)
                        .textSelection(.enabled)

                    HStack(spacing: 8) {
                        StatusBadge(status: service.status)
                        if service.isFavorite {
                            Label("Favorite", systemImage: "star.fill")
                                .font(.caption)
                                .foregroundStyle(.yellow)
                        }
                    }
                }

                Spacer(minLength: 8)

                if store.isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                }
            }
        }
    }

    private func detailGrid(for service: BrewService) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
            DetailRow(label: "Status", value: service.status.title)
            DetailRow(label: "User", value: service.userText)
            DetailRow(label: "PID", value: service.pidText)
            DetailRow(label: "Exit Code", value: service.exitCode.map(String.init) ?? "-")
            DetailRow(label: "Plist / File", value: service.fileText, selectable: true, copyable: service.file?.isEmpty == false)

            if let command = service.info?.command {
                DetailRow(label: "Command", value: command, selectable: true, copyable: true)
            }
            if let workingDirectory = service.info?.workingDirectory {
                DetailRow(label: "Working Dir", value: workingDirectory, selectable: true, copyable: true)
            }
            if let logPath = service.info?.logPath {
                DetailRow(label: "Log", value: logPath, selectable: true, copyable: true)
            }
            if let errorLogPath = service.info?.errorLogPath {
                DetailRow(label: "Error Log", value: errorLogPath, selectable: true, copyable: true)
            }
            if let refreshedAt = service.lastRefreshedAt {
                DetailRow(label: "Last Refresh", value: refreshedAt.formatted(date: .abbreviated, time: .standard))
            }
        }
    }

    private func serviceErrorPanel(for service: BrewService) -> some View {
        InspectorPanel {
            Label("Service Error", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(.red)

            Text(serviceErrorMessage(for: service))
                .font(.callout)
                .textSelection(.enabled)

            if let logPath = service.info?.errorLogPath ?? service.info?.logPath {
                HStack(spacing: 7) {
                    Image(systemName: "doc.text")
                        .foregroundStyle(.secondary)
                        .frame(width: 18)
                    Text(logPath)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                    Spacer(minLength: 8)
                    Button {
                        Clipboard.copy(logPath)
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .imageScale(.small)
                    }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .help("Copy log path")
                    .accessibilityLabel("Copy log path")
                }
            }
        }
    }

    private func serviceErrorMessage(for service: BrewService) -> String {
        let base = if let error = service.error, !error.isEmpty {
            error
        } else {
            "Homebrew reports this service in an error state."
        }

        let guidance = store.runActionsWithSudo
            ? BrewCommandError.sudoPermissionDeniedLogGuidance
            : BrewCommandError.permissionDeniedLogGuidance
        return "\(base) \(guidance)"
    }

    private func historySection(for service: BrewService) -> some View {
        InspectorPanel("Action History") {
            let history = store.history(for: service.name)
            if history.isEmpty {
                ContentUnavailableView(
                    "No actions recorded",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Actions for \(service.name) will appear here.")
                )
                .frame(maxWidth: .infinity, minHeight: 96)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(history) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .center, spacing: 10) {
                                Image(systemName: item.succeeded ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(item.succeeded ? .green : .red)
                                    .frame(width: 18)
                                Text(item.action?.title ?? item.actionRawValue)
                                    .fontWeight(.medium)
                                Text(item.createdAt.formatted(date: .abbreviated, time: .standard))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("exit \(item.exitCode)")
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }

                            HStack(spacing: 7) {
                                Image(systemName: "terminal")
                                    .foregroundStyle(.secondary)
                                    .frame(width: 18)
                                Text(item.displayCommandLine)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                    .textSelection(.enabled)
                                Spacer(minLength: 8)
                                Button {
                                    Clipboard.copy(item.displayCommandLine)
                                } label: {
                                    Image(systemName: "doc.on.doc")
                                        .imageScale(.small)
                                }
                                .buttonStyle(.borderless)
                                .controlSize(.small)
                                .help("Copy command")
                                .accessibilityLabel("Copy command")
                            }
                        }
                        .font(.callout)
                        .padding(.vertical, 5)

                        if item.id != history.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }
}

private struct DetailRow: View {
    var label: String
    var value: String
    var selectable = false
    var copyable = false

    var body: some View {
        GridRow {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 98, alignment: .leading)
            HStack(spacing: 6) {
                valueText
                    .frame(maxWidth: .infinity, alignment: .leading)

                if copyable && value != "-" {
                    Button {
                        Clipboard.copy(value)
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .imageScale(.small)
                    }
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                    .help("Copy \(label)")
                    .accessibilityLabel("Copy \(label)")
                }
            }
        }
    }

    @ViewBuilder
    private var valueText: some View {
        let text = Text(value)
            .lineLimit(2)
            .truncationMode(.middle)

        if selectable {
            text.textSelection(.enabled)
        } else {
            text
        }
    }
}
