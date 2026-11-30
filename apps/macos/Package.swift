// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "NotchThing",
    platforms: [
        .macOS("14.2")
    ],
    products: [
        .executable(name: "NotchThing", targets: ["NotchThing"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0")
    ],
    targets: [
        .executableTarget(
            name: "NotchThing",
            dependencies: [
                .product(name: "Sparkle", package: "Sparkle")
            ],
            swiftSettings: [
                .defaultIsolation(MainActor.self)
            ]
        ),
        .testTarget(
            name: "NotchThingTests",
            dependencies: ["NotchThing"],
            swiftSettings: [
                .defaultIsolation(MainActor.self)
            ]
        )
    ]
)
