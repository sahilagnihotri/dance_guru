// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DanceGuruStore",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "DanceGuruStore", targets: ["DanceGuruStore"]),
    ],
    dependencies: [
        .package(path: "../DanceGuruKit"),
    ],
    targets: [
        .target(name: "DanceGuruStore", dependencies: ["DanceGuruKit"]),
        .testTarget(name: "DanceGuruStoreTests", dependencies: ["DanceGuruStore"]),
    ]
)
