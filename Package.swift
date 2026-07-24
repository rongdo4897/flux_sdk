// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "flux_sdk",
    platforms: [
        .iOS(.v15),
        .macOS(.v14),
        .tvOS(.v17),
        .watchOS(.v10),
        .visionOS(.v1)
    ],
    products: [
        .library(
            name: "FluxSdk",
            targets: ["FluxSdk"]
        ),
    ],
    targets: [
        .target(
            name: "FluxSdk"
        ),
        .testTarget(
            name: "FluxSdkTests",
            dependencies: ["FluxSdk"]
        ),
    ]
)
