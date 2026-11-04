// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Hydragram",
    platforms: [.macOS("26.0")],
    targets: [
        .target(name: "HydragramCore"),
        .executableTarget(name: "Hydragram", dependencies: ["HydragramCore"]),
        .executableTarget(name: "infoplist", dependencies: ["HydragramCore"]),
        .testTarget(name: "HydragramCoreTests", dependencies: ["HydragramCore"]),
        .testTarget(name: "HydragramTests", dependencies: ["Hydragram"]),
    ]
)
