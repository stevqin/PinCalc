// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "PinCalc", platforms: [.macOS(.v14)], targets: [
    .target(name: "Core", resources: [.process("Sounds")]),
    .executableTarget(name: "PinCalc", dependencies: ["Core"]),
    .testTarget(name: "CoreTests", dependencies: ["Core"])
])
