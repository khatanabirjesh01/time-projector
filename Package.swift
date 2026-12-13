// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TimeProjector",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "TimeProjector", targets: ["TimeProjector"])
    ],
    targets: [
        .executableTarget(
            name: "TimeProjector",
            path: "Sources/TimeProjector"
        ),
        .testTarget(
            name: "TimeProjectorTests",
            dependencies: ["TimeProjector"],
            path: "Tests/TimeProjectorTests"
        )
    ]
)
