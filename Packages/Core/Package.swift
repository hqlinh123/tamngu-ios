// swift-tools-version: 5.9
import PackageDescription

/// Lõi của app, không chứa giao diện tính năng:
/// - Domain: entity, protocol repository/service, use case (Swift thuần, chỉ Foundation)
/// - DataLayer: hiện thực repository bằng API, Keychain, UserDefaults, StoreKit, thông báo, giọng đọc
/// - MockData: dữ liệu mẫu + repository giả lập cho Preview, test, chạy thử
/// - DesignSystem: màu, font, icon, component SwiftUI dùng chung
let package = Package(
    name: "Core",
    defaultLocalization: "vi",
    platforms: [.iOS(.v17), .watchOS(.v10)],
    products: [
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "DataLayer", targets: ["DataLayer"]),
        .library(name: "MockData", targets: ["MockData"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
    ],
    targets: [
        .target(name: "Domain"),
        .target(name: "DataLayer", dependencies: ["Domain"], resources: [.process("Resources")]),
        .target(name: "MockData", dependencies: ["Domain"]),
        .target(name: "DesignSystem"),
        .testTarget(name: "DomainTests", dependencies: ["Domain", "MockData"]),
        .testTarget(name: "DataLayerTests", dependencies: ["DataLayer", "Domain"]),
    ]
)
