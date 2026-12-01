// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "instrument",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [.library(name: "Instrument", targets: ["Instrument"])],
    dependencies: [
        .package(url: "https://github.com/rule-codes/acoustics", branch: "main"),
        .package(url: "https://github.com/rule-codes/acoustics-cavity", branch: "main"),
        .package(url: "https://github.com/rule-codes/acoustics-membrane", branch: "main"),
        .package(url: "https://github.com/rule-codes/acoustics-plate", branch: "main"),
        .package(url: "https://github.com/rule-codes/acoustics-resonator", branch: "main"),
        .package(url: "https://github.com/rule-codes/acoustics-shell", branch: "main"),
        .package(url: "https://github.com/rule-codes/acoustics-string", branch: "main"),
        .package(url: "https://github.com/rule-codes/signal", branch: "main"),
        .package(url: "https://github.com/rule-codes/dependency", branch: "main"),
        .package(url: "https://github.com/rule-codes/level", branch: "main"),
        .package(url: "https://github.com/rule-codes/mesh", branch: "main"),
        .package(url: "https://github.com/rule-codes/numeric", branch: "main"),
        .package(url: "https://github.com/rule-codes/pitch", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
    ],
    targets: [
        .target(
            name: "Instrument",
            dependencies: [
                .product(name: "Acoustics", package: "acoustics"),
                .product(name: "Acoustics Cavity", package: "acoustics-cavity"),
                .product(name: "Acoustics Membrane", package: "acoustics-membrane"),
                .product(name: "Acoustics Plate", package: "acoustics-plate"),
                .product(name: "Acoustics Resonator", package: "acoustics-resonator"),
                .product(name: "Acoustics Shell", package: "acoustics-shell"),
                .product(name: "Acoustics String", package: "acoustics-string"),
                .product(name: "Dependency", package: "dependency"),
                .product(name: "Level", package: "level"),
                .product(name: "Mesh", package: "mesh"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Pitch", package: "pitch"),
                .product(name: "Random", package: "random"),
            ]
        ),
        .testTarget(
            name: "Instrument Tests",
            dependencies: [
                .target(name: "Instrument"),
                .product(name: "Dependency", package: "dependency"),
                .product(name: "Signal", package: "signal"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
