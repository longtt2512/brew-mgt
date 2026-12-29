import Foundation
import SwiftData

@Model
final class ServicePreference {
    @Attribute(.unique) var serviceName: String
    var isFavorite: Bool
    var createdAt: Date
    var updatedAt: Date

    init(serviceName: String, isFavorite: Bool = false, createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.serviceName = serviceName
        self.isFavorite = isFavorite
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
