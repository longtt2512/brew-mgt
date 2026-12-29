import Foundation
import SwiftData

enum SwiftDataContainer {
    static let schema = Schema([
        ServicePreference.self,
        ActionHistory.self,
        AppSettings.self
    ])

    static func make(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )

        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }
}
