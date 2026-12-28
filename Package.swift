// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Dictator",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "CTinyASR",
            linkerSettings: [
                .unsafeFlags(["-L\(Context.packageDirectory)/vendor/lib"]),
                .linkedLibrary("tinyasr"),
            ]
        ),
        .target(name: "DictatorCore", dependencies: ["CTinyASR"]),
        .executableTarget(name: "Dictator", dependencies: ["DictatorCore"]),
        .executableTarget(name: "transcribe-file", dependencies: ["DictatorCore"]),
    ]
)
