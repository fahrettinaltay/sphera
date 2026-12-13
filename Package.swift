// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Sphera",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "SpheraCore", targets: ["SpheraCore"]),
        .executable(name: "Sphera", targets: ["Sphera"])
    ],
    targets: [
        .target(
            name: "SpheraCore",
            path: "Sources/SpheraCore"
        ),
        .executableTarget(
            name: "Sphera",
            dependencies: ["SpheraCore"],
            path: "Sources/Sphera"
        ),
        .testTarget(
            name: "SpheraTests",
            dependencies: ["SpheraCore"],
            path: "Tests/SpheraTests"
        )
    ]
)
