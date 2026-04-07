// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacCleaner",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .executable(name: "MacCleaner", targets: ["MacCleaner"]),
    ],
    targets: [
        .target(
            name: "MacCleanerCore",
            path: "Sources/MacCleanerCore"
        ),
        .executableTarget(
            name: "MacCleaner",
            dependencies: ["MacCleanerCore"],
            path: "Sources/MacCleaner"
        ),
        .testTarget(
            name: "MacCleanerTests",
            dependencies: ["MacCleanerCore"],
            path: "Tests/MacCleanerTests"
        ),
    ]
)
