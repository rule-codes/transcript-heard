// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "transcript-heard",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [.library(name: "Transcript Heard", targets: ["Transcript Heard"])],
    dependencies: [
        .package(url: "https://github.com/rule-codes/transcript", branch: "main"),
        .package(url: "https://github.com/rule-codes/rational", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
    ],
    targets: [
        .target(
            name: "Transcript Heard",
            dependencies: [
                .product(name: "Transcript", package: "transcript"),
                .product(name: "Rational", package: "rational"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
            ]
        ),
        .testTarget(
            name: "Transcript Heard Tests",
            dependencies: [
                .target(name: "Transcript Heard"),
                .product(name: "Transcript", package: "transcript"),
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
