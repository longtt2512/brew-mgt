import Foundation

enum AppMode: String, CaseIterable, Identifiable, Hashable {
    case services
    case packages

    var id: String { rawValue }

    var title: String {
        switch self {
        case .services: "Services"
        case .packages: "Packages"
        }
    }

    var systemImage: String {
        switch self {
        case .services: "cpu"
        case .packages: "shippingbox"
        }
    }
}
