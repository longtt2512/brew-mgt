// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BrewDock",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "BrewDock", targets: ["BrewDock"])
    ],
    targets: [
        .executableTarget(
            name: "BrewDock",
            path: "BrewDock"
        ),
        .testTarget(
            name: "BrewDockTests",
            dependencies: ["BrewDock"],
            path: "Tests/BrewDockTests"
        )
    ]
)
