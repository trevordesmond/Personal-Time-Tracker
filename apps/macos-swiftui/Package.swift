// swift-tools-version: 6.0
import Foundation
import PackageDescription

let packageDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()

func hasSwiftSources(at relativePath: String) -> Bool {
    let dirURL = packageDir.appendingPathComponent(relativePath)
    guard let entries = try? FileManager.default.contentsOfDirectory(atPath: dirURL.path) else {
        return false
    }
    return entries.contains { $0.hasSuffix(".swift") }
}

var products: [Product] = [
    .library(name: "PTTCore", targets: ["PTTCore"]),
    .executable(name: "ptt-cli", targets: ["ptt-cli"]),
]

var targets: [Target] = [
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
    .testTarget(
        name: "PTTCoreTests",
        dependencies: ["PTTCore"],
        path: "Tests/PTTCoreTests"
    ),
]

if hasSwiftSources(at: "Sources/PTTMacApp") {
    products.append(.executable(name: "PTTMacApp", targets: ["PTTMacApp"]))
    targets.append(
        .executableTarget(
            name: "PTTMacApp",
            dependencies: ["PTTCore"],
            path: "Sources/PTTMacApp"
        )
    )
}

if hasSwiftSources(at: "Tests/PTTMacAppTests") && hasSwiftSources(at: "Sources/PTTMacApp") {
    targets.append(
        .testTarget(
            name: "PTTMacAppTests",
            dependencies: ["PTTCore", "PTTMacApp"],
            path: "Tests/PTTMacAppTests"
        )
    )
}

let package = Package(
    name: "PersonalTimeTracker",
    platforms: [
        .macOS(.v14),
    ],
    products: products,
    targets: targets
)
