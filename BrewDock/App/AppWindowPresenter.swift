import AppKit
import SwiftUI

enum AppWindowPresenter {
    private static let dashboardIdentifier = NSUserInterfaceItemIdentifier("BrewDockDashboardWindow")
    @MainActor private static weak var dashboardWindow: NSWindow?

    @MainActor
    static func registerDashboardWindow(_ window: NSWindow) {
        window.identifier = dashboardIdentifier
        dashboardWindow = window
    }

    @MainActor
    static func presentDashboard(requestWindow: (() -> Void)? = nil) {
        activateApplication()

        if bringDashboardWindowForward() {
            return
        }

        requestWindow?()
        retryBringDashboardWindowForward()
    }

    @MainActor
    private static func activateApplication() {
        let app = NSApplication.shared
        app.unhide(nil)
        NSRunningApplication.current.activate(options: [.activateAllWindows])
        app.activate()
    }

    @MainActor
    private static func retryBringDashboardWindowForward() {
        Task { @MainActor in
            for delay in [100_000_000, 250_000_000, 500_000_000] {
                try? await Task.sleep(nanoseconds: UInt64(delay))
                activateApplication()

                if bringDashboardWindowForward() {
                    return
                }
            }
        }
    }

    @MainActor
    @discardableResult
    private static func bringDashboardWindowForward() -> Bool {
        guard let window = dashboardWindow ?? matchingDashboardWindow() else {
            return false
        }

        if window.isMiniaturized {
            window.deminiaturize(nil)
        }

        window.collectionBehavior.insert(.fullScreenPrimary)
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()

        dashboardWindow = window
        return true
    }

    @MainActor
    private static func matchingDashboardWindow() -> NSWindow? {
        let windows = NSApplication.shared.windows

        return windows.first { $0.identifier == dashboardIdentifier }
            ?? windows.first { $0.title == "BrewDock" && $0.canBecomeKey }
            ?? windows.first { $0.canBecomeKey && !$0.isSheet && $0.contentView != nil }
    }
}

struct DashboardWindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        registerWindow(for: view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        registerWindow(for: nsView)
    }

    private func registerWindow(for view: NSView) {
        DispatchQueue.main.async {
            guard let window = view.window else {
                return
            }

            AppWindowPresenter.registerDashboardWindow(window)
        }
    }
}
