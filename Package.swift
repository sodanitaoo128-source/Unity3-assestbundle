// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "AEON",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "AEON", targets: ["AEON"])
    ],
    targets: [
        .target(name: "AEON", path: "Sources/AEON")
    ]
)
