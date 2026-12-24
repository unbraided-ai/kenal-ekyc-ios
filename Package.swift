// swift-tools-version: 5.9
// Kenal eKYC iOS SDK 1.1.1, binary distribution. Generated at release; do not edit by hand.
import PackageDescription

let releaseAssets = "https://github.com/unbraided-ai/kenal-ekyc-ios/releases/download/1.1.1"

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
            checksum: "3c502694fc3de30572c4c62d58968b7a5c8a691783fb3355b17ef987369145ff"
        ),
        .binaryTarget(
            name: "KenalEkycPassportModels",
            url: "\(releaseAssets)/KenalEkycPassportModels.xcframework.zip",
            checksum: "f0d996b934fc8147bd8915123974dc4540800296fbc6450d349b7b3cb0a12846"
        ),
        .binaryTarget(
            name: "KenalEkycNfc",
            url: "\(releaseAssets)/KenalEkycNfc.xcframework.zip",
            checksum: "119f6c7bb429c7ea08074f824c02acd362a1b83a35939d406c9f8c805145b729"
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
