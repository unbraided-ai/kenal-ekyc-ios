// swift-tools-version: 5.9
// Kenal eKYC iOS SDK 1.0.0, binary distribution. Generated at release; do not edit by hand.
import PackageDescription

let releaseAssets = "https://github.com/unbraided-ai/kenal-ekyc-ios/releases/download/1.0.0"

let package = Package(
    name: "KenalEkyc",
    platforms: [.iOS("15.1")],
    products: [
        .library(name: "KenalEkyc", targets: ["KenalEkyc", "KenalEkycDependencies"]),
        .library(name: "KenalEkycPassport", targets: ["KenalEkycPassportModels"]),
    ],
    dependencies: [
        // Exact: the KenalEkyc binary is compiled against these versions.
        .package(url: "https://github.com/unbraided-ai/onnxruntime-swift-package-manager.git", exact: "1.24.2"),
        .package(url: "https://github.com/aws-amplify/amplify-swift.git", exact: "2.64.0"),
        .package(url: "https://github.com/aws-amplify/amplify-ui-swift-liveness.git", exact: "1.5.2"),
    ],
    targets: [
        .binaryTarget(
            name: "KenalEkyc",
            url: "\(releaseAssets)/KenalEkyc.xcframework.zip",
            checksum: "80c3bb6a3051bb36094ff0391c900ff5bf90ff6c94087523538629b67e31c47e"
        ),
        .binaryTarget(
            name: "KenalEkycPassportModels",
            url: "\(releaseAssets)/KenalEkycPassportModels.xcframework.zip",
            checksum: "5c8c88402dbfac0b7b22c5a4175964a07a3665d65b064bff27b621067167ef9d"
        ),
        // Links the binary's dependencies into the app. No SDK code.
        .target(
            name: "KenalEkycDependencies",
            dependencies: [
                "KenalEkyc",
                .product(name: "onnxruntime", package: "onnxruntime-swift-package-manager"),
                .product(name: "Amplify", package: "amplify-swift"),
                .product(name: "AWSCognitoAuthPlugin", package: "amplify-swift"),
                .product(name: "FaceLiveness", package: "amplify-ui-swift-liveness"),
            ],
            path: "Sources/KenalEkycDependencies"
        ),
    ]
)
