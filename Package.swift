// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SimpleManager",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "SimpleManager",
            path: "Sources/SimpleManager",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "SimpleManagerTests",
            dependencies: ["SimpleManager"],
            path: "Tests/SimpleManagerTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)