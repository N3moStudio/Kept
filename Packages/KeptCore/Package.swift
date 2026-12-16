// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "KeptCore",
    defaultLocalization: "en",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "KeptCore", targets: ["KeptCore"])
    ],
    targets: [
        .target(
            name: "KeptCore",
            resources: [.process("Resources")]
        )
    ]
)
