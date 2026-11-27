// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PersonalTimeTracker",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(name: "PTTCore", targets: ["PTTCore"]),
        .executable(name: "ptt-cli", targets: ["ptt-cli"]),
        .executable(name: "PTTMacApp", targets: ["PTTMacApp"]),
    ],
    targets: [
        .target(
            name: "PTTCore",
            path: "Sources/PTTCore",
            linkerSettings: [
                .linkedLibrary("sqlite3"),
            ]
        ),
        .executableTarget(
            name: "ptt-cli",
            dependencies: ["PTTCore"],
            path: "Sources/ptt-cli"
        ),
        .executableTarget(
            name: "PTTMacApp",
            dependencies: ["PTTCore"],
            path: "Sources/PTTMacApp"
        ),
        .testTarget(
            name: "PTTCoreTests",
            dependencies: ["PTTCore"],
            path: "Tests/PTTCoreTests"
        ),
        .testTarget(
            name: "PTTMacAppTests",
            dependencies: ["PTTCore", "PTTMacApp"],
            path: "Tests/PTTMacAppTests"
        ),
    ]
)
