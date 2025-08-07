// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LogicMasteringAU",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "LogicMasteringAU",
            targets: ["LogicMasteringAU"]),
    ],
    targets: [
        .target(
            name: "LogicMasteringAU",
            dependencies: [],
            path: "Sources"
        ),
    ]
)