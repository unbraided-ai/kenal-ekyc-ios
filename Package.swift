// swift-tools-version: 5.9
// Kenal eKYC iOS SDK 1.2.0, binary distribution. Generated at release; do not edit by hand.
import PackageDescription

let releaseAssets = "https://github.com/unbraided-ai/kenal-ekyc-ios/releases/download/1.2.0"

let package = Package(
    name: "KenalEkyc",
    platforms: [.iOS("15.1")],
    products: [
        .library(name: "KenalEkyc", targets: ["KenalEkyc", "KenalEkycDependencies"]),
        .library(name: "KenalEkycPassport", targets: ["KenalEkycPassportModels"]),
        .library(name: "KenalEkycNfc", targets: ["KenalEkycNfc", "KenalEkycNfcDependencies"]),
    ],
    dependencies: [
        // Exact: the KenalEkyc binary is compiled against these versions.
        .package(url: "https://github.com/unbraided-ai/onnxruntime-swift-package-manager.git", exact: "1.24.2"),
        .package(url: "https://github.com/aws-amplify/amplify-swift.git", exact: "2.64.0"),
        .package(url: "https://github.com/aws-amplify/amplify-ui-swift-liveness.git", exact: "1.5.2"),
        // Exact: the KenalEkycNfc binary is compiled against this version. Only apps that add KenalEkycNfc use it.
        .package(url: "https://github.com/AndyQ/NFCPassportReader.git", exact: "3.0.1"),
    ],
    targets: [
        .binaryTarget(
            name: "KenalEkyc",
            url: "\(releaseAssets)/KenalEkyc.xcframework.zip",
            checksum: "ec33a19ca6c97ddcc41746c80fadb350be7286fc3a9cedfdda1ece8d5bd89c7c"
        ),
        .binaryTarget(
            name: "KenalEkycPassportModels",
            url: "\(releaseAssets)/KenalEkycPassportModels.xcframework.zip",
            checksum: "e9ef6099a31351e72b42bc99fe8ef52e34a72fe789a44ab151b48cb673465b56"
        ),
        .binaryTarget(
            name: "KenalEkycNfc",
            url: "\(releaseAssets)/KenalEkycNfc.xcframework.zip",
            checksum: "c6d255ba21f7824536199154bb08b08350e60eb1132f5f27539518ac24256e6f"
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
        // Links the chip module's dependencies into the app and keeps its engine in a static link. No SDK code.
        .target(
            name: "KenalEkycNfcDependencies",
            dependencies: [
                "KenalEkycNfc",
                "KenalEkyc",
                "KenalEkycDependencies",
                .product(name: "NFCPassportReader", package: "NFCPassportReader"),
            ],
            path: "Sources/KenalEkycNfcDependencies"
        ),
    ]
)
