// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "Fihris",
    products: [.library(name: "Fihris", targets: ["Fihris"])],
    targets: [
        .target(name: "Fihris"),
        // Runs the shared vectors:  swift run FihrisVectors ..
        .executableTarget(name: "FihrisVectors", dependencies: ["Fihris"]),
    ]
)
