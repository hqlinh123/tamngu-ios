// swift-tools-version: 5.9
import PackageDescription

/// Tầng trình bày (Presentation), mỗi tính năng là một module độc lập theo MVVM.
/// Module tính năng chỉ phụ thuộc PresentationKit (đã kèm Domain + DesignSystem + Navigation),
/// không phụ thuộc Data và không import lẫn nhau — điều hướng qua `Route`.
let features = [
    "Onboarding", "Auth", "Home", "Learning", "Vocabulary", "Reading",
    "Games", "Discover", "Profile", "Payments", "ProgressFeature", "SystemStates",
]

let package = Package(
    name: "Features",
    defaultLocalization: "vi",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "Navigation", targets: ["Navigation"]),
        .library(name: "PresentationKit", targets: ["PresentationKit"]),
    ] + features.map { .library(name: $0, targets: [$0]) },
    dependencies: [
        .package(path: "../Core"),
    ],
    targets: [
        .target(name: "Navigation"),
        .target(name: "PresentationKit", dependencies: [
            "Navigation",
            .product(name: "Domain", package: "Core"),
            .product(name: "DesignSystem", package: "Core"),
            .product(name: "MockData", package: "Core"),
        ]),
        .testTarget(name: "FeatureTests", dependencies: ["Auth", "Learning", "Vocabulary", "Profile", "Payments", "Home", .product(name: "MockData", package: "Core")]),
    ] + features.map { .target(name: $0, dependencies: ["PresentationKit"]) }
)
