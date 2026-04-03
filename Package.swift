// swift-tools-version: 6.0

import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "ErrorMacros",
    platforms: [.macOS(.v13)],
    products: [
        .library(
            name: "ErrorMacros",
            targets: ["ErrorMacros"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "600.0.1"),
    ],
    targets: [
        .macro(
            name: "ErrorMacrosPlugin",
            dependencies: [
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "ErrorMacros",
            dependencies: ["ErrorMacrosPlugin"]
        ),
        .testTarget(
            name: "ErrorMacrosTests",
            dependencies: [
                "ErrorMacrosPlugin",
                .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax"),
            ]
        ),
    ]
)
