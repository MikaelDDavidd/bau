// swift-tools-version: 6.2
import PackageDescription

let core: [SwiftSetting] = [.treatAllWarnings(as: .error)]
let app: [SwiftSetting] = [.treatAllWarnings(as: .error), .defaultIsolation(MainActor.self)]

let package = Package(
    name: "Bau",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "BauCore", swiftSettings: core),
        .executableTarget(name: "Bau", dependencies: ["BauCore"], swiftSettings: app),
        .testTarget(name: "BauCoreTests", dependencies: ["BauCore"], swiftSettings: core),
    ]
)
