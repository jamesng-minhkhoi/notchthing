// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "NotchPlayer",
    platforms: [
        .macOS("14.2")
    ],
    products: [
        .executable(name: "NotchPlayer", targets: ["NotchPlayer"])
    ],
    targets: [
        .executableTarget(
            name: "NotchPlayer",
            swiftSettings: [
                .defaultIsolation(MainActor.self)
            ]
        ),
        .testTarget(
            name: "NotchPlayerTests",
            dependencies: ["NotchPlayer"],
            swiftSettings: [
                .defaultIsolation(MainActor.self)
            ]
        )
    ]
)
