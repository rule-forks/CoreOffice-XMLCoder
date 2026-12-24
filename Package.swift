// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "CoreOffice-XMLCoder",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "XMLCoder", targets: ["XMLCoder"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/w3c-xml", branch: "main")
    ],
    targets: [
        .target(
            name: "XMLCoder",
            dependencies: [
                .product(name: "W3C XML", package: "w3c-xml")
            ]
        ),
        .testTarget(
            name: "XMLCoderTests",
            dependencies: [.target(name: "XMLCoder")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "XMLCoder Fork Tests",
            dependencies: [.target(name: "XMLCoder")]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro, .test].contains(target.type) {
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
