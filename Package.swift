// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MarkFlow",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/apple/swift-markdown.git", branch: "main"),
    ],
    targets: [
        .executableTarget(
            name: "MarkFlow",
            dependencies: [
                .product(name: "Markdown", package: "swift-markdown"),
            ],
            path: "Sources",
            resources: [
                .process("Resources"),
            ]
        ),
    ]
)
