// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "SideButtons",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "SideButtonsCore"),
        .executableTarget(name: "SideButtons", dependencies: ["SideButtonsCore"]),
        .testTarget(name: "SideButtonsCoreTests", dependencies: ["SideButtonsCore"]),
    ]
)
