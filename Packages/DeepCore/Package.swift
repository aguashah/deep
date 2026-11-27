// swift-tools-version: 6.0
import PackageDescription

// Pure, UI-free logic: exercises, CO2/O2 tables, curriculum, scoring, ranks, training-load warnings.
// Kept in a package so it is unit-tested on macOS with `swift test` (no simulator needed).
let package = Package(
    name: "DeepCore",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [.library(name: "DeepCore", targets: ["DeepCore"])],
    targets: [
        // Always optimised, even in Debug: the music is synthesised in real time on the audio thread.
        .target(name: "DeepCore", swiftSettings: [.swiftLanguageMode(.v5), .unsafeFlags(["-O"])]),
        .testTarget(name: "DeepCoreTests", dependencies: ["DeepCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
