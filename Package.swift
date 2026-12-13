// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PixelPomo",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "PixelPomo",
            path: "Sources/PixelPomo",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
