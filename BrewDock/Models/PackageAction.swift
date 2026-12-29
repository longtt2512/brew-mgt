import Foundation

enum PackageAction: String, CaseIterable, Identifiable, Sendable {
    case upgrade
    case uninstall
    case pin
    case unpin

    var id: String { rawValue }

    var title: String {
        switch self {
        case .upgrade:   "Upgrade"
        case .uninstall: "Uninstall"
        case .pin:       "Pin"
        case .unpin:     "Unpin"
        }
    }

    var systemImage: String {
        switch self {
        case .upgrade:   "arrow.up.circle"
        case .uninstall: "trash"
        case .pin:       "pin"
        case .unpin:     "pin.slash"
        }
    }

    var requiresConfirmation: Bool {
        self == .uninstall
    }

    func arguments(for package: BrewPackage) -> [String] {
        switch self {
        case .upgrade:
            package.kind == .cask
                ? ["upgrade", "--cask", package.name]
                : ["upgrade", package.name]
        case .uninstall:
            package.kind == .cask
                ? ["uninstall", "--cask", package.name]
                : ["uninstall", package.name]
        case .pin:
            ["pin", package.name]
        case .unpin:
            ["unpin", package.name]
        }
    }
}
