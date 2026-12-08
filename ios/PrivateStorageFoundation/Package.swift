// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SnaparaPrivateStorageFoundation",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "SnaparaPrivateStorageFoundation", targets: ["SnaparaPrivateStorageFoundation"])
    ],
    targets: [
        .target(name: "SnaparaPrivateStorageFoundation"),
        .testTarget(name: "SnaparaPrivateStorageFoundationTests", dependencies: ["SnaparaPrivateStorageFoundation"])
    ]
)
