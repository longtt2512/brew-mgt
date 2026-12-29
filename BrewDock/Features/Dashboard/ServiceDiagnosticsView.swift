import SwiftUI

struct ServiceDiagnosticsView: View {
    @EnvironmentObject private var store: ServiceStore
    var service: BrewService

    var body: some View {
        InspectorPanel("Diagnostics") {
            if let path = store.diagnosticLogPath(for: service) {
                VStack(alignment: .leading, spacing: 10) {
                    logActions(for: path)

                    if let error = store.diagnosticError(for: service) {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.callout)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let snapshot = store.diagnosticSnapshot(for: service) {
                        snapshotSummary(snapshot)

                        if !snapshot.hints.isEmpty {
                            hintList(snapshot.hints)
                        }

                        ScrollView {
                            Text(snapshot.content)
                                .font(.system(.caption, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                                .padding(10)
                        }
                        .frame(minHeight: 120, maxHeight: 220)
                        .background(BrewDockTheme.raisedPanel, in: RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.secondary.opacity(0.2))
                        }
                    } else {
                        ContentUnavailableView(
                            "No log loaded",
                            systemImage: "doc.text.magnifyingglass",
                            description: Text("Load the last 100 lines to inspect recent service output.")
                        )
                        .frame(maxWidth: .infinity, minHeight: 120)
                    }
                }
            } else {
                ContentUnavailableView(
                    "No log path available",
                    systemImage: "doc.text",
                    description: Text("This service did not report a log path in Homebrew JSON.")
                )
                .frame(maxWidth: .infinity, minHeight: 120)
            }
        }
    }

    private func logActions(for path: String) -> some View {
        HStack(spacing: 8) {
            Button {
                Task { await store.loadDiagnostics(for: service) }
            } label: {
                Label(store.diagnosticSnapshot(for: service) == nil ? "Load Last 100 Lines" : "Refresh Log", systemImage: "arrow.clockwise")
            }
            .disabled(store.isBusy)

            Button {
                ServiceFileActions.open(path)
            } label: {
                Label("Open Log", systemImage: "arrow.up.right.square")
            }

            Button {
                ServiceFileActions.reveal(path)
            } label: {
                Label("Reveal", systemImage: "folder")
            }

            Button {
                Clipboard.copy(path)
            } label: {
                Label("Copy Path", systemImage: "doc.on.doc")
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func snapshotSummary(_ snapshot: ServiceLogSnapshot) -> some View {
        HStack(spacing: 10) {
            Label("\(snapshot.lineCount) lines", systemImage: "list.bullet.rectangle")
                .font(.caption)
                .foregroundStyle(.secondary)
            if snapshot.isTruncated {
                Label("Tail only", systemImage: "scissors")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(snapshot.capturedAt.formatted(date: .omitted, time: .standard))
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private func hintList(_ hints: [ServiceLogHint]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(hints) { hint in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: hint.systemImage)
                        .foregroundStyle(.orange)
                        .frame(width: 18)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(hint.title)
                            .fontWeight(.medium)
                        Text(hint.message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }
}
