// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Cheeks",
    platforms: [.macOS("27.0")],
    targets: [
        .target(name: "CheeksModel"),
        .target(name: "CheeksBar", dependencies: ["CheeksModel"]),
        .target(name: "CheeksTidy", dependencies: ["CheeksModel", "CheeksSwitches"]),
        .target(name: "CheeksSwitches", dependencies: ["CheeksModel"]),
        .target(name: "CheeksMark", dependencies: ["CheeksModel"]),
        .target(name: "CheeksShelf", dependencies: ["CheeksModel", "CheeksMark"]),
        .target(name: "CheeksSettings", dependencies: ["CheeksModel", "CheeksMark"]),
        .executableTarget(name: "Cheeks", dependencies: ["CheeksModel", "CheeksBar", "CheeksTidy", "CheeksSwitches", "CheeksMark", "CheeksShelf", "CheeksSettings"]),
        .testTarget(name: "CheeksModelTests", dependencies: ["CheeksModel"]),
        .testTarget(name: "CheeksBarTests", dependencies: ["CheeksBar"]),
        .testTarget(name: "CheeksTidyTests", dependencies: ["CheeksTidy"]),
        .testTarget(name: "CheeksSwitchesTests", dependencies: ["CheeksSwitches"]),
        .testTarget(name: "CheeksShelfTests", dependencies: ["CheeksShelf"]),
    ]
)
