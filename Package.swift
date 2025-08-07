// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LogicMasteringTool",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "LogicMasteringTool",
            targets: ["LogicMasteringTool"]),
        .library(
            name: "LogicMasteringCore",
            targets: ["LogicMasteringCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.2.0"),
    ],
    targets: [
        .executableTarget(
            name: "LogicMasteringTool",
            dependencies: [
                "LogicMasteringCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            path: "Sources/LogicMasteringTool"
        ),
        .target(
            name: "LogicMasteringCore",
            dependencies: [],
            path: "Sources/LogicMasteringCore"
        ),
        .testTarget(
            name: "LogicMasteringTests",
            dependencies: ["LogicMasteringCore"]
        ),
    ]
)