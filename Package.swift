// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "CreateNewMD",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "CreateNewMD-CLI", targets: ["CreateNewMD-CLI"]),
        .executable(name: "CreateNewMD-App", targets: ["CreateNewMD-App"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.2.0"),
    ],
    targets: [
        .target(
            name: "CreateNewMDBase",
            dependencies: []),
        .executableTarget(
            name: "CreateNewMD-CLI",
            dependencies: [
                "CreateNewMDBase",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]),
        .executableTarget(
            name: "CreateNewMD-App",
            dependencies: [
                "CreateNewMDBase"
            ]),
    ]
)
