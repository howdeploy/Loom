// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Hosted",
    dependencies: [
        .package(path: "../Loom"),
        .package(path: "../LoomTelegram")
    ],
    targets: [
        .executableTarget(name: "host-loomc", dependencies: [
            .product(name: "LoomCore", package: "Loom"),
            .product(name: "LoomTools", package: "Loom"),
            .product(name: "LoomTelegram", package: "LoomTelegram")
        ])
    ]
)
