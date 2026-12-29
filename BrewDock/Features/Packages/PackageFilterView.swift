import SwiftUI

enum PackageFilter: String, CaseIterable, Identifiable, Hashable {
    case all, formulae, casks, outdated, pinned, orphans

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:      "All Packages"
        case .formulae: "Formulae"
        case .casks:    "Casks"
        case .outdated: "Outdated"
        case .pinned:   "Pinned"
        case .orphans:  "Orphans"
        }
    }

    var systemImage: String {
        switch self {
        case .all:      "shippingbox"
        case .formulae: "terminal"
        case .casks:    "app.badge"
        case .outdated: "arrow.up.circle"
        case .pinned:   "pin"
        case .orphans:  "leaf.arrow.triangle.circlepath"
        }
    }
    var helpText: String {
        switch self {
        case .all:      return "All installed Homebrew packages"
        case .formulae: return "Formulae — command-line tools and libraries installed with brew install"
        case .casks:    return "Casks — macOS applications and GUI tools installed with brew install --cask"
        case .outdated: return "Packages with a newer version available. Click Upgrade in the detail panel."
        case .pinned:   return "Pinned formulae — version is frozen and will not be upgraded automatically"
        case .orphans:  return "Packages Homebrew considers unneeded (no other installed package depends on them). Click Detect Orphans in the toolbar to scan."
        }
    }
}

struct PackageFilterView: View {
    @EnvironmentObject private var store: PackageStore

    var body: some View {
        List(selection: $store.selectedFilter) {
            Section {
                ForEach(PackageFilter.allCases) { filter in
                    HStack(spacing: 10) {
                        Label(filter.title, systemImage: filter.systemImage)
                            .labelStyle(.titleAndIcon)
                        Spacer()
                        if filter == .orphans {
                            OrphansBadge(
                                scanned: store.orphanScanCompleted,
                                count: store.count(for: filter),
                                emphasized: store.selectedFilter == filter
                            )
                        } else {
                            PkgCountBadge(
                                value: store.count(for: filter),
                                emphasized: store.selectedFilter == filter
                            )
                        }
                    }
                    .tag(filter)
                    .padding(.vertical, 2)
                    .help(filter.helpText)
                }
            } header: {
                Text("Installed via Homebrew")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textCase(nil)
                    .padding(.bottom, 2)
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if store.isLoading {
                        Label("Loading…", systemImage: "arrow.triangle.2.circlepath")
                    } else {
                        Label("\(store.packages.count) packages installed", systemImage: "shippingbox")
                    }
                }
                .font(.caption)
                .textCase(nil)
            }
        }
        .listStyle(.sidebar)
    }
}

private struct PkgCountBadge: View {
    var value: Int
    var emphasized: Bool

    var body: some View {
        Text("\(value)")
            .font(.caption)
            .fontWeight(.medium)
            .monospacedDigit()
            .foregroundStyle(emphasized ? .white : .secondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(
                emphasized ? BrewDockTheme.accent : Color.secondary.opacity(0.12),
                in: Capsule()
            )
    }
}

private struct OrphansBadge: View {
    var scanned: Bool
    var count: Int
    var emphasized: Bool

    var body: some View {
        let label = scanned ? "\(count)" : "?"
        let fg: Color = emphasized ? .white : (scanned && count > 0 ? .red : .secondary)
        let bg: Color = emphasized ? BrewDockTheme.accent
            : (scanned && count > 0 ? .red.opacity(0.12) : Color.secondary.opacity(0.12))

        Text(label)
            .font(.caption)
            .fontWeight(.medium)
            .monospacedDigit()
            .foregroundStyle(fg)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(bg, in: Capsule())
    }
}
