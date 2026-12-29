// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "DictaTide",
    platforms: [.macOS(.v14)],
    targets: [
        .target(
            name: "CTinyASR",
            linkerSettings: [
                .unsafeFlags(["-L\(Context.packageDirectory)/vendor/lib"]),
                .linkedLibrary("tinyasr"),
            ]
        ),
        .target(name: "DictaTideCore", dependencies: ["CTinyASR"]),
        .executableTarget(name: "DictaTide", dependencies: ["DictaTideCore"]),
        .executableTarget(name: "transcribe-file", dependencies: ["DictaTideCore"]),
    ]
)
