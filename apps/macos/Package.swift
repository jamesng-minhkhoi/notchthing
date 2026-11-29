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
    targets: [
        .executableTarget(
            name: "NotchThing",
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
