import AppKit
import SwiftUI

struct BrewDockMenuBar: View {
    @EnvironmentObject private var store: ServiceStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if store.favoriteServices.isEmpty {
            Text("No favorite services")
                .foregroundStyle(.secondary)
        } else {
            ForEach(store.favoriteServices) { service in
                Menu {
                    Label(service.status.title, systemImage: statusSymbol(for: service.status))
                    if store.runActionsWithSudo {
                        Text("Open BrewDock to run sudo actions")
                            .foregroundStyle(.secondary)
                    }
                    Divider()
                    Button("Start") {
                        Task { await store.perform(.start, on: service.name, useSudo: false) }
                    }
                    Button("Stop") {
                        Task { await store.perform(.stop, on: service.name, useSudo: false) }
                    }
                    Button("Restart") {
                        Task { await store.perform(.restart, on: service.name, useSudo: false) }
                    }
                } label: {
                    Label("\(service.name) - \(service.status.title)", systemImage: statusSymbol(for: service.status))
                }
                .disabled(store.isBusy || store.runActionsWithSudo)
            }
        }

        Divider()

        Button("Open BrewDock") {
            AppWindowPresenter.presentDashboard {
                openWindow(id: "dashboard")
            }
        }

        Button("Refresh") {
            Task { await store.refresh() }
        }
        .disabled(store.isBusy)

        Button {
            AppQuitter.quit()
        } label: {
            Label("Quit BrewDock", systemImage: "power")
        }
    }

    private func statusSymbol(for status: BrewServiceStatus) -> String {
        switch status {
        case .started:
            "checkmark.circle.fill"
        case .stopped:
            "stop.circle.fill"
        case .error:
            "exclamationmark.triangle.fill"
        case .unknown:
            "questionmark.circle.fill"
        }
    }
}
