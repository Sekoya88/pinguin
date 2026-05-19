// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Pinguin",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Pinguin", targets: ["Pinguin"]),
    ],
    targets: [
        .executableTarget(
            name: "Pinguin",
            path: "Sources/Pinguin",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "PinguinTests",
            dependencies: ["Pinguin"],
            path: "Tests/PinguinTests"
        ),
    ]
)
