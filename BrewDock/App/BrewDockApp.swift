import SwiftData
import SwiftUI

@main
struct BrewDockApp: App {
    @StateObject private var store: ServiceStore
    @StateObject private var packageStore: PackageStore
    private let modelContainer: ModelContainer
    @AppStorage("appearanceMode") private var appearanceMode = AppearanceMode.system.rawValue

    @MainActor
    init() {
        let container: ModelContainer
        do {
            container = try SwiftDataContainer.make()
        } catch {
            fatalError("Unable to create SwiftData container: \(error)")
        }

        self.modelContainer = container
        _store = StateObject(wrappedValue: ServiceStore(modelContext: container.mainContext))
        _packageStore = StateObject(wrappedValue: PackageStore())
    }

    private var resolvedColorScheme: ColorScheme? {
        AppearanceMode(rawValue: appearanceMode)?.colorScheme
    }

    var body: some Scene {
        Window("BrewDock \(AppVersion.current)", id: "dashboard") {
            DashboardView()
                .environmentObject(store)
                .environmentObject(packageStore)
                .modelContainer(modelContainer)
                .background(DashboardWindowAccessor())
                .preferredColorScheme(resolvedColorScheme)
                .task { await store.refresh() }
                .task { await store.autoRefreshLoop() }
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Refresh Services") {
                    Task { await store.refresh() }
                }
                .keyboardShortcut("r")
            }

            CommandGroup(replacing: .appTermination) {
                Button("Quit BrewDock") {
                    AppQuitter.quit()
                }
                .keyboardShortcut("q")
            }
        }

        MenuBarExtra("BrewDock", systemImage: "cup.and.saucer.fill") {
            BrewDockMenuBar()
                .environmentObject(store)
                .modelContainer(modelContainer)
        }
    }
}
