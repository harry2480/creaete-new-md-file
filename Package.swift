// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "QuickMark",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "quickmark", targets: ["QuickMarkCLI"]),
        .executable(name: "QuickMarkApp", targets: ["QuickMarkApp"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.2.0"),
    ],
    targets: [
        .target(
            name: "QuickMarkBase",
            dependencies: []),
        .executableTarget(
            name: "QuickMarkCLI",
            dependencies: [
                "QuickMarkBase",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]),
        .executableTarget(
            name: "QuickMarkApp",
            dependencies: [
                "QuickMarkBase"
            ]),
    ]
)
