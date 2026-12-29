import SwiftUI

struct ServiceActionButtons: View {
    var service: BrewService
    var isBusy: Bool
    var runningAction: BrewServiceAction?
    var usesSudo: Bool = false
    var onAction: (BrewServiceAction) -> Void

    var body: some View {
        HStack(spacing: 7) {
            ForEach(BrewServiceAction.serviceActions) { action in
                Button {
                    onAction(action)
                } label: {
                    if runningAction == action {
                        ProgressView()
                            .controlSize(.small)
                            .frame(width: 18, height: 18)
                    } else {
                        Label(action.title, systemImage: usesSudo ? "lock.shield" : action.systemImage)
                    }
                }
                .disabled(isBusy)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .tint(tint(for: action))
                .help(helpText(for: action))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func helpText(for action: BrewServiceAction) -> String {
        if usesSudo {
            return "Run \(action.title) \(service.name) with sudo"
        }

        if action == .start, service.needsRestartForStartRecovery {
            return "Recover \(service.name) by restarting the loaded Homebrew service"
        }

        return "\(action.title) \(service.name)"
    }

    private func tint(for action: BrewServiceAction) -> Color {
        switch action {
        case .start, .restart:
            BrewDockTheme.accent
        case .stop, .stopKeep:
            .secondary
        case .kill, .uninstall:
            .red
        case .cleanup, .upgrade:
            BrewDockTheme.accent
        }
    }
}
