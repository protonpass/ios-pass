// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

var platforms: [SupportedPlatform] = [
    .macOS(.v12),
    .iOS(.v17),
    .tvOS(.v16),
    .watchOS(.v8)
]

let package = Package(
    name: "Screens",
    defaultLocalization: "en",
    platforms: platforms,
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "Screens",
            targets: ["Screens"]),
    ],
    dependencies: [
        .package(name: "Core", path: "../Core"),
        .package(name: "Client", path: "../Client"),
        .package(name: "Entities", path: "../Entities"),
        .package(name: "UseCases", path: "../UseCases"),
        .package(name: "DesignSystem", path: "../DesignSystem"),
        .package(name: "DIComposition", path: "../DIComposition"),
        .package(url: "https://github.com/protonpass/swift-macro", exact: "1.0.0"),
        .package(url: "https://github.com/ProtonMail/protoncore_ios", from: "39.0.0"),
        .package(url: "https://github.com/protonpass/DocScanner", .upToNextMajor(from: "0.2.3")),
        .package(url: "https://github.com/hmlongco/Factory", exact: "3.5.2"),
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "Screens",
            dependencies: [
                .product(name: "Core", package: "Core"),
                .product(name: "Client", package: "Client"),
                .product(name: "Entities", package: "Entities"),
                .product(name: "UseCases", package: "UseCases"),
                .product(name: "DesignSystem", package: "DesignSystem"),
                .product(name: "Macro", package: "swift-macro"),
                .product(name: "DocScanner", package: "DocScanner"),
                .product(name: "ProtonCoreLoginUI", package: "protoncore_ios"),
                .product(name: "ProtonCoreUIFoundations", package: "protoncore_ios"),
                .product(name: "ProtonCorePaymentsV2", package: "protoncore_ios"),
                .product(name: "ProtonCorePasswordChange", package: "protoncore_ios"),
                .product(name: "FactoryKit", package: "Factory"),
                .product(name: "DIComposition", package: "DIComposition"),
            ],
            resources: [.process("Resources")],
            swiftSettings: [
              .defaultIsolation(MainActor.self),
              .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
              .enableUpcomingFeature("InferIsolatedConformances")
            ]
        ),
        .testTarget(
            name: "ScreensTests",
            dependencies: [
                "Screens",
                .product(name: "ClientMocks", package: "Client"),
                .product(name: "CoreMocks", package: "Core"),
                .product(name: "EntitiesMocks", package: "Entities"),
                .product(name: "DIComposition", package: "DIComposition"),
                .product(name: "FactoryTesting", package: "Factory"),
            ],
            path: "Tests"
        )
    ],
    swiftLanguageModes: [.version("6")]
)
