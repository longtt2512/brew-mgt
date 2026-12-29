import SwiftUI

enum ServiceFilter: String, CaseIterable, Identifiable, Hashable {
    case all
    case running
    case stopped
    case error
    case favorites

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            "All"
        case .running:
            "Running"
        case .stopped:
            "Stopped"
        case .error:
            "Error"
        case .favorites:
            "Favorites"
        }
    }

    var systemImage: String {
        switch self {
        case .all:
            "list.bullet"
        case .running:
            "play.circle"
        case .stopped:
            "stop.circle"
        case .error:
            "exclamationmark.triangle"
        case .favorites:
            "star"
        }
    }
}

struct ServiceFilterView: View {
    @EnvironmentObject private var store: ServiceStore

    var body: some View {
        List(selection: $store.selectedFilter) {
            Section {
                ForEach(ServiceFilter.allCases) { filter in
                    HStack(spacing: 10) {
                        Label(filter.title, systemImage: filter.systemImage)
                            .labelStyle(.titleAndIcon)
                        Spacer()
                        CountBadge(value: store.count(for: filter), emphasized: store.selectedFilter == filter)
                    }
                    .tag(filter)
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Homebrew services")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textCase(nil)
                    .padding(.bottom, 2)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if store.autoRefreshEnabled {
                        Label("Auto refresh on", systemImage: "timer")
                    } else {
                        Label("Manual refresh", systemImage: "hand.tap")
                    }
                    if let lastRefreshDate = store.lastRefreshDate {
                        Text(lastRefreshDate.formatted(date: .omitted, time: .standard))
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.caption)
                .textCase(nil)
            }
        }
        .listStyle(.sidebar)
    }
}

private struct CountBadge: View {    var value: Int
    var emphasized: Bool

    var body: some View {
        Text("\(value)")
            .font(.caption)
            .fontWeight(.medium)
            .monospacedDigit()
            .foregroundStyle(emphasized ? .white : .secondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(emphasized ? BrewDockTheme.accent : Color.secondary.opacity(0.12), in: Capsule())
    }
}

