import AppKit

enum AppQuitter {
    @MainActor
    static func quit() {
        NSApplication.shared.terminate(nil)
    }
}
