// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "che-latex-mcp",
    platforms: [
        .macOS(.v15)
    ],
    dependencies: [
        .package(url: "https://github.com/PsychQuant/che-mcp-kit-swift.git", .upToNextMinor(from: "0.3.0"))
    ],
    targets: [
        .executableTarget(
            name: "che-latex-mcp",
            dependencies: [
                .product(name: "CheMCPKit", package: "che-mcp-kit-swift")
            ]
        ),
        .testTarget(
            name: "che-latex-mcpTests",
            dependencies: ["che-latex-mcp"]
        )
    ]
)
