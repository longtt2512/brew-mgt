import SwiftUI

struct ServiceListView: View {
    @EnvironmentObject private var store: ServiceStore

    var body: some View {
        VStack(spacing: 0) {
            ServiceSummaryStrip()
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

            Divider()

            Table(store.filteredServices, selection: $store.selectedServiceName) {
                TableColumn("Service") { service in
                    HStack(spacing: 8) {
                        Button {
                            store.toggleFavorite(service)
                        } label: {
                            Image(systemName: service.isFavorite ? "star.fill" : "star")
                                .foregroundStyle(service.isFavorite ? .yellow : .secondary)
                                .frame(width: 18, height: 18)
                        }
                        .buttonStyle(.plain)
                        .help(service.isFavorite ? "Remove favorite" : "Add favorite")

                        Text(service.name)
                            .fontWeight(.medium)
                            .lineLimit(1)
                    }
                }
                .width(min: 190, ideal: 240)

                TableColumn("Status") { service in
                    StatusBadge(status: service.status)
                }
                .width(min: 104, ideal: 118, max: 136)

                TableColumn("PID") { service in
                    Text(service.pidText)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(service.pid == nil ? .secondary : .primary)
                        .monospacedDigit()
                }
                .width(min: 60, ideal: 72, max: 90)

                TableColumn("User") { service in
                    Text(service.userText)
                        .lineLimit(1)
                        .foregroundStyle(service.user == nil ? .secondary : .primary)
                }
                .width(min: 110, ideal: 140)

                TableColumn("Actions") { service in
                    ServiceRowActions(
                        service: service,
                        isBusy: store.isBusy,
                        onUpgrade: { Task { await store.perform(.upgrade, on: service.name) } },
                        onUninstall: {
                            store.selectedServiceName = service.name
                            store.pendingUninstallFromContext = service
                        }
                    )
                }
                .width(min: 72, ideal: 90, max: 110)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

/// Inline upgrade/uninstall buttons for each service row.
struct ServiceRowActions: View {
    var service: BrewService
    var isBusy: Bool
    var onUpgrade: () -> Void
    var onUninstall: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onUpgrade) {
                Image(systemName: "arrow.up.circle")
                    .foregroundStyle(BrewDockTheme.accent)
            }
            .buttonStyle(.borderless)
            .help("Upgrade \(service.name)")
            .disabled(isBusy)

            Spacer(minLength: 0)

            Button(action: onUninstall) {
                Image(systemName: "trash")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.borderless)
            .help("Uninstall \(service.name)")
            .disabled(isBusy)
        }
        .frame(maxWidth: .infinity)
    }
}

struct StatusBadge: View {
    var status: BrewServiceStatus

    var body: some View {
        Label(status.title, systemImage: symbolName)
            .font(.caption)
            .fontWeight(.medium)
            .labelStyle(.titleAndIcon)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(foregroundColor)
            .background(backgroundColor, in: Capsule())
            .lineLimit(1)
    }

    private var symbolName: String {
        BrewDockTheme.symbol(for: status)
    }

    private var foregroundColor: Color {
        BrewDockTheme.color(for: status)
    }

    private var backgroundColor: Color {
        foregroundColor.opacity(0.12)
    }
}

private struct ServiceSummaryStrip: View {
    @EnvironmentObject private var store: ServiceStore

    var body: some View {
        HStack(spacing: 10) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ServiceMetric(title: "Total", value: store.count(for: .all), color: .primary, systemImage: "server.rack")
                    ServiceMetric(title: "Running", value: store.count(for: .running), color: .green, systemImage: "play.circle.fill")
                    ServiceMetric(title: "Stopped", value: store.count(for: .stopped), color: .secondary, systemImage: "stop.circle.fill")
                    ServiceMetric(title: "Errors", value: store.count(for: .error), color: .red, systemImage: "exclamationmark.triangle.fill")
                    ServiceMetric(title: "Favorites", value: store.count(for: .favorites), color: .yellow, systemImage: "star.fill")
                }
            }
            .scrollIndicators(.hidden)

            if store.isRefreshing {
                ProgressView()
                    .controlSize(.small)
            } else if let lastRefreshDate = store.lastRefreshDate {
                Text("Updated \(lastRefreshDate.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

private struct ServiceMetric: View {
    var title: String
    var value: Int
    var color: Color
    var systemImage: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .foregroundStyle(color)
            Text(title)
                .foregroundStyle(.secondary)
            Text("\(value)")
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .font(.caption)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.secondary.opacity(0.08), in: Capsule())
    }
}
