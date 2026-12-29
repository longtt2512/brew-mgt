import SwiftUI

struct PackageListView: View {
    @EnvironmentObject private var store: PackageStore
    @State private var sortOrder = [KeyPathComparator(\BrewPackage.sortableSize, order: .reverse)]

    private var sortedPackages: [BrewPackage] {
        store.filteredPackages.sorted(using: sortOrder)
    }

    var body: some View {
        VStack(spacing: 0) {
            PackageSummaryStrip()
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

            Divider()

            Table(sortedPackages, selection: $store.selectedPackageName, sortOrder: $sortOrder) {
                TableColumn("Package", value: \.name) { pkg in
                    HStack(spacing: 8) {
                        Image(systemName: pkg.kind == .cask ? "app.badge" : "terminal")
                            .foregroundStyle(pkg.kind == .cask ? Color.purple : BrewDockTheme.accent)
                            .frame(width: 18)
                        Text(pkg.name)
                            .fontWeight(.medium)
                            .lineLimit(1)
                    }
                }
                .width(min: 160, ideal: 220)

                TableColumn("Version", value: \.installedVersion) { pkg in
                    Text(pkg.displayVersion)
                        .font(.system(.body, design: .monospaced))
                        .lineLimit(1)
                }
                .width(min: 90, ideal: 110, max: 150)

                TableColumn("Available", value: \.latestVersionText) { pkg in
                    if pkg.isOutdated, !pkg.latestVersionText.isEmpty, pkg.latestVersionText != "-" {
                        Text(pkg.latestVersionText)
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(Color.orange)
                            .lineLimit(1)
                    }
                }
                .width(min: 90, ideal: 110, max: 150)

                TableColumn("Size", value: \.sortableSize) { pkg in
                    Text(pkg.sizeText)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(sizeColor(for: pkg.sortableSize))
                        .lineLimit(1)
                }
                .width(min: 72, ideal: 90, max: 110)

                TableColumn("Actions") { pkg in
                    PackageRowActions(
                        package: pkg,
                        isBusy: store.isBusy,
                        onUpgrade: { Task { await store.perform(.upgrade, on: pkg) } },
                        onReveal: pkg.installedPath.map { path in
                            { NSWorkspace.shared.selectFile(path, inFileViewerRootedAtPath: "") }
                        },
                        onUninstall: {
                            store.selectedPackageName = pkg.id
                            store.pendingUninstallFromContext = pkg
                        }
                    )
                }
                .width(min: 100, ideal: 130, max: 160)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func sizeColor(for bytes: Int) -> Color {
        if bytes == 0 { return .secondary }
        if bytes > 200_000_000 { return .red }
        if bytes > 100_000_000 { return .orange }
        return .primary
    }
}

/// Inline action buttons shown directly in each table row.
struct PackageRowActions: View {
    var package: BrewPackage
    var isBusy: Bool
    var onUpgrade: () -> Void
    var onReveal: (() -> Void)?
    var onUninstall: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            if package.isOutdated, !package.isPinned {
                Button(action: onUpgrade) {
                    Image(systemName: "arrow.up.circle")
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.borderless)
                .help("Upgrade to \(package.latestVersionText)")
            }

            if let reveal = onReveal {
                Button(action: reveal) {
                    Image(systemName: "folder")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help("Reveal in Finder")
            }

            Spacer(minLength: 0)

            Button(action: onUninstall) {
                Image(systemName: "trash")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.borderless)
            .help("Uninstall \(package.name)")
            .disabled(isBusy)
        }
        .frame(maxWidth: .infinity)
    }
}

struct PackageStatusBadge: View {
    var package: BrewPackage

    var body: some View {
        if package.isPinned {
            Chip("Pinned", image: "pin.fill", color: .blue)
        } else if package.isOutdated {
            Chip("Outdated", image: "arrow.up.circle", color: .orange)
        } else {
            Chip("Current", image: "checkmark.circle", color: .green)
        }
    }

    private struct Chip: View {
        var label: String; var image: String; var color: Color
        init(_ label: String, image: String, color: Color) {
            self.label = label; self.image = image; self.color = color
        }
        var body: some View {
            Label(label, systemImage: image)
                .font(.caption).fontWeight(.medium)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .foregroundStyle(color)
                .background(color.opacity(0.12), in: Capsule())
                .lineLimit(1)
        }
    }
}

private struct PackageSummaryStrip: View {
    @EnvironmentObject private var store: PackageStore

    var body: some View {
        HStack(spacing: 10) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    PkgMetric("Total",    value: store.count(for: .all),      color: .primary,             image: "shippingbox")
                    PkgMetric("Formulae", value: store.count(for: .formulae), color: BrewDockTheme.accent,  image: "terminal")
                    PkgMetric("Casks",    value: store.count(for: .casks),    color: .purple,              image: "app.badge")
                    PkgMetric("Outdated", value: store.count(for: .outdated), color: .orange,              image: "arrow.up.circle")
                    PkgMetric("Pinned",   value: store.count(for: .pinned),   color: .blue,                image: "pin")
                    PkgMetric("Orphans",  value: store.count(for: .orphans),  color: .red,                 image: "leaf.arrow.triangle.circlepath")
                }
            }
            .scrollIndicators(.hidden)
            if store.isLoading { ProgressView().controlSize(.small) }
        }
    }

    private struct PkgMetric: View {
        var title: String; var value: Int; var color: Color; var image: String
        init(_ title: String, value: Int, color: Color, image: String) {
            self.title = title; self.value = value; self.color = color; self.image = image
        }
        var body: some View {
            HStack(spacing: 6) {
                Image(systemName: image).foregroundStyle(color)
                Text(title).foregroundStyle(.secondary)
                Text("\(value)").fontWeight(.semibold).monospacedDigit()
            }
            .font(.caption)
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(Color.secondary.opacity(0.08), in: Capsule())
        }
    }
}
