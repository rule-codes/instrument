// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "instrument",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "Instrument", targets: ["Instrument"]),
        .library(name: "Instrument Kettledrum", targets: ["Instrument Kettledrum"]),
        .library(name: "Instrument Trumpet", targets: ["Instrument Trumpet"]),
        .library(name: "Instrument Test Support", targets: ["Instrument Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/acoustics", branch: "main", traits: ["Bessel", "Cavity", "Plate", "Resonator", "Shell", "String", "Tube"]),
        .package(url: "https://github.com/rule-codes/signal", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/level", branch: "main"),
        .package(url: "https://github.com/rule-codes/numeric", branch: "main"),
        .package(url: "https://github.com/rule-codes/pitch", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
        .package(url: "https://github.com/rule-codes/pair", branch: "main"),
        .package(url: "https://github.com/rule-codes/rational", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-cache", branch: "main"),
        .package(url: "https://github.com/rule-codes/nist-fips-180", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/thread", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
    ],
    targets: [
        .target(
            name: "Instrument",
            dependencies: [
                .product(name: "Product Macro", package: "product"),
                .product(name: "Pair", package: "pair"),
                .product(name: "File Cache", package: "file-cache"),
                .product(name: "NIST FIPS 180", package: "nist-fips-180"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Acoustics", package: "acoustics"),
                .product(name: "Acoustics Cavity", package: "acoustics"),
                .product(name: "Acoustics Plate", package: "acoustics"),
                .product(name: "Acoustics Resonator", package: "acoustics"),
                .product(name: "Acoustics Shell", package: "acoustics"),
                .product(name: "Acoustics String", package: "acoustics"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Level", package: "level"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Pitch", package: "pitch"),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
            ],
            plugins: [.plugin(name: "File Cache Edition", package: "file-cache")]
        ),
        .target(
            name: "Instrument Kettledrum",
            dependencies: [
                .target(name: "Instrument"),
                .product(name: "Acoustics Membrane", package: "acoustics"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
            ]
        ),
        .target(
            name: "Instrument Trumpet",
            dependencies: [
                .target(name: "Instrument"),
                .product(name: "Acoustics Tube", package: "acoustics"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Product Macro", package: "product"),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
            ]
        ),
        .target(
            name: "Instrument Test Support",
            dependencies: [
                .target(name: "Instrument"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Pitch", package: "pitch"),
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Instrument Tests",
            dependencies: [
                .target(name: "Instrument Test Support"),
                .target(name: "Instrument"),
                .target(name: "Instrument Kettledrum"),
                .target(name: "Instrument Trumpet"),
                .product(name: "Byte", package: "byte"),
                .product(name: "File Cache", package: "file-cache"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Rational", package: "rational"),
                .product(name: "Signal", package: "signal"),
                .product(name: "Thread", package: "thread"),
                .product(name: "Random", package: "random"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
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
