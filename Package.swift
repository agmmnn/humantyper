// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HumanTyper",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "HumanTyperCore", targets: ["HumanTyperCore"]),
        .executable(name: "humantyper", targets: ["HumanTyperCLI"])
    ],
    targets: [
        .target(
            name: "HumanTyperCore",
            path: "Sources/HumanTyperCore"
        ),
        .executableTarget(
            name: "HumanTyperCLI",
            dependencies: ["HumanTyperCore"],
            path: "Sources/HumanTyperCLI"
        ),
        .testTarget(
            name: "HumanTyperTests",
            dependencies: ["HumanTyperCore"],
            path: "Tests/HumanTyperTests"
        )
    ]
)
