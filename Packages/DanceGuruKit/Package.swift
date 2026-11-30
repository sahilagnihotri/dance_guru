// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DanceGuruKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "DanceGuruKit", targets: ["DanceGuruKit"]),
    ],
    targets: [
        .target(
            name: "DanceGuruKit",
            resources: [.copy("Resources/steps")]
        ),
        .testTarget(
            name: "DanceGuruKitTests",
            dependencies: ["DanceGuruKit"]
        ),
    ]
)
