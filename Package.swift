// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Noutra",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .executable(name: "Noutra", targets: ["Noutra"])
    ],
    targets: [
        .binaryTarget(
            name: "llama",
            path: "Vendor/llama.xcframework"
        ),
        .executableTarget(
            name: "Noutra",
            dependencies: ["llama"],
            path: "Sources/Noutra",
            resources: [.copy("Fonts")],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("FoundationModels"),
                .linkedFramework("Carbon"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Metal"),
                .linkedFramework("Accelerate"),
                .linkedLibrary("c++"),
                .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])
            ]
        ),
        .testTarget(name: "NoutraTests", dependencies: ["Noutra"])
    ]
)
