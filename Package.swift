// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AudeHubFramePacing",
    products: [.library(name: "AudeHubFramePacing", targets: ["AudeHubFramePacing"])],
    targets: [
        .target(name: "AudeHubFramePacing"),
        .testTarget(name: "AudeHubFramePacingTests", dependencies: ["AudeHubFramePacing"])
    ]
)
