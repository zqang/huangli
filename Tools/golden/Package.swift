// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "golden", platforms: [.macOS(.v26)],
    dependencies: [.package(url: "https://github.com/6tail/lunar-swift.git", exact: "1.2.0")],
    targets: [.executableTarget(name: "golden", dependencies: [.product(name: "LunarSwift", package: "lunar-swift")],
                                swiftSettings: [.defaultIsolation(MainActor.self)])])
