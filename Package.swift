// swift-tools-version: 6.0.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "LLDomain",
    platforms: [
        .iOS(.v16),
        .macOS(.v13) // macOS Catalina or newer
    ],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "LLDomain",
            targets: ["LLDomain"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/beemol/LLApiService.git", from: "0.2.0"),
        .package(url: "https://github.com/beemol/LLCore.git", from: "0.2.0")
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "LLDomain",
            dependencies: [.product(name: "LLApiService", package: "LLApiService"),
                           .product(name: "LLCore", package: "LLCore")]
        ),
        .testTarget(
            name: "LLDomainTests",
            dependencies: ["LLDomain",
                           .product(name: "LLApiService", package: "LLApiService"),
                           .product(name: "LLCore", package: "LLCore")]
        ),
    ],
    swiftLanguageModes: [.v6]
)
