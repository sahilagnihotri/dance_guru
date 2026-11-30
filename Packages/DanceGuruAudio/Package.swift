// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DanceGuruAudio",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "DanceGuruAudio", targets: ["DanceGuruAudio"]),
    ],
    targets: [
        .target(name: "DanceGuruAudio"),
        .testTarget(
            name: "DanceGuruAudioTests",
            dependencies: ["DanceGuruAudio"]
        ),
    ]
)
