// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MediaPlayerMac",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "MediaPlayerMac", targets: ["MediaPlayerMac"]),
        .library(name: "PlayerKit", targets: ["PlayerKit"]),
    ],
    targets: [
        // libmpv from Homebrew (`brew install mpv pkg-config`).
        .systemLibrary(name: "CMpv", pkgConfig: "mpv", providers: [.brew(["mpv"])]),
        // Pure Foundation logic: tag parsing, lyrics, library models. Unit tested.
        .target(name: "PlayerKit"),
        .executableTarget(name: "MediaPlayerMac", dependencies: ["CMpv", "PlayerKit"]),
        .testTarget(name: "PlayerKitTests", dependencies: ["PlayerKit"]),
    ]
)
