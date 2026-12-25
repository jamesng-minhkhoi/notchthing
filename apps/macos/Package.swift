// swift-tools-version: 6.2
import Foundation
import PackageDescription

// NT_APPSTORE=1 builds the App Store edition: same app, without the updater Apple doesn't allow there.
let isAppStore = ProcessInfo.processInfo.environment["NT_APPSTORE"] == "1"
// NT_TESTSHOP=1 replaces the App Store's till with one that charges nothing. Never for uploading.
let isTestShop = ProcessInfo.processInfo.environment["NT_TESTSHOP"] == "1"
let editionSettings: [SwiftSetting] = [.defaultIsolation(MainActor.self)] + (isAppStore ? [.define("APPSTORE")] : [])
    + (isAppStore && isTestShop ? [.define("TESTSHOP")] : [])

let package = Package(
    name: "NotchThing",
    platforms: [
        .macOS("14.2")
    ],
    products: [
        .executable(name: "NotchThing", targets: ["NotchThing"])
    ],
    dependencies: isAppStore ? [] : [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.6.0")
    ],
    targets: [
        .executableTarget(
            name: "NotchThing",
            dependencies: isAppStore ? [] : [
                .product(name: "Sparkle", package: "Sparkle")
            ],
            swiftSettings: editionSettings
        ),
        .testTarget(
            name: "NotchThingTests",
            dependencies: ["NotchThing"],
            swiftSettings: editionSettings
        )
    ]
)
