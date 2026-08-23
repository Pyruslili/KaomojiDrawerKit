// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "KaomojiDrawerKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "KaomojiDrawerKit", targets: ["KaomojiDrawerKit"])
    ],
    targets: [
        .target(
            name: "KaomojiDrawerKit",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "KaomojiDrawerKitTests",
            dependencies: ["KaomojiDrawerKit"]
        )
    ]
)
