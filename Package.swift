// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NowMindfulCore",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [.library(name: "NowMindfulCore", targets: ["NowMindfulCore"])],
    targets: [
        .target(name: "NowMindfulCore", path: "Shared", exclude: ["Activity", "Visuals"], sources: ["Core"], resources: [.process("Resources")]),
        .testTarget(name: "CoreTests", dependencies: ["NowMindfulCore"], path: "Tests/CoreTests")
    ]
)
