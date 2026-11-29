// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Diktat",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "DiktatCore", targets: ["DiktatCore"]),
    ],
    targets: [
        .target(name: "DiktatCore"),
        .testTarget(
            name: "DiktatCoreTests",
            dependencies: ["DiktatCore"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
