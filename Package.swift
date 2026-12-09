// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "XXPhotoBrowser",
    platforms: [
        // Kingfisher 8.x 与 Alamofire 5.12 均要求最低 iOS 15
        .iOS(.v15)
    ],
    products: [
        // 核心库：零第三方依赖，使用系统内置的图片/LivePhoto 加载器
        .library(name: "XXPhotoBrowser", targets: ["XXPhotoBrowser"]),
        // 可选：Kingfisher 图片加载适配层
        .library(name: "XXPhotoBrowserKingfisher", targets: ["XXPhotoBrowserKingfisher"]),
        // 可选：Alamofire LivePhoto 下载适配层
        .library(name: "XXPhotoBrowserAlamofire", targets: ["XXPhotoBrowserAlamofire"])
    ],
    dependencies: [
        .package(url: "https://github.com/onevcat/Kingfisher.git", from: "8.0.0"),
        .package(url: "https://github.com/Alamofire/Alamofire.git", from: "5.12.0")
    ],
    targets: [
        // 核心 target —— 不依赖 Kingfisher / Alamofire
        .target(
            name: "XXPhotoBrowser",
            resources: [
                .process("Resources")
            ]
        ),
        // 可选适配层 target —— 依赖核心 + Kingfisher
        .target(
            name: "XXPhotoBrowserKingfisher",
            dependencies: [
                "XXPhotoBrowser",
                .product(name: "Kingfisher", package: "Kingfisher")
            ]
        ),
        // 可选适配层 target —— 依赖核心 + Alamofire
        .target(
            name: "XXPhotoBrowserAlamofire",
            dependencies: [
                "XXPhotoBrowser",
                .product(name: "Alamofire", package: "Alamofire")
            ]
        )
    ],
    swiftLanguageVersions: [.v5]
)
