// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VividCharts",
    platforms: [.iOS(.v17)],
    products: [.library(name: "VividCharts", targets: ["VividCharts"])],
    targets: [
        .target(name: "VividCharts"),
        .testTarget(name: "VividChartsTests", dependencies: ["VividCharts"])
    ]
)
