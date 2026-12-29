import SwiftUI

struct CommandOutputView: View {
    var result: BrewCommandResult?

    var body: some View {
        InspectorPanel("Latest Command Output") {
            if let result {
                HStack {
                    Text(result.displayLine)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                    Spacer()
                    Text("exit \(result.exitCode)")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(result.succeeded ? .green : .red)
                        .monospacedDigit()
                }

                ScrollView {
                    Text(outputText(for: result))
                        .font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(10)
                }
                .frame(minHeight: 110, maxHeight: 180)
                .background(BrewDockTheme.raisedPanel, in: RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.secondary.opacity(0.2))
                }
            } else {
                ContentUnavailableView(
                    "No command output",
                    systemImage: "terminal",
                    description: Text("No service action has produced output for this selection.")
                )
                .frame(maxWidth: .infinity, minHeight: 104)
            }
        }
    }

    private func outputText(for result: BrewCommandResult) -> String {
        let stdout = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        let stderr = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)

        if stdout.isEmpty && stderr.isEmpty {
            return "(no output)"
        }

        if stdout.isEmpty {
            return stderr
        }

        if stderr.isEmpty {
            return stdout
        }

        return stdout + "\n" + stderr
    }
}
