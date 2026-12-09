# XXPhotoBrowser（Swift / SPM 版）

本仓库已完全 Swift 化：所有 Objective-C 源码、CocoaPods 规格、OC Demo 及其 Pods 依赖均已**删除**，仓库中不存在任何 OC 代码；SPM 只编译 `Sources/` 下的纯 Swift 代码。

核心库 `XXPhotoBrowser` **零第三方依赖**；Kingfisher / Alamofire 已拆为**可选 product**，按需引入。仓库自带一个 **Swift / UIKit 编写的 Demo 工程**（iOS 15+）。

## 与原版的差异

- **语言**：全部为 Swift，OC 分类改为 `extension`，block 改为闭包，`NS_ENUM` 改为 Swift `enum`，`@optional` 协议方法改为带默认实现的 protocol extension。
- **移除的第三方依赖**：IJKPlayer、AFNetworking、SDWebImage、SJPlayer、YYWebImage、ZFPlayer，相关代码已全部删除。
- **内置重写**：原 OC 库 `GKSliderView`（进度条）与 `GKLivePhotoManager`（LivePhoto 合成）已用 Swift 重写并内置为 `XXSliderView` / `XXLivePhotoManager`，无需额外依赖。
- **可选适配层**：Kingfisher（网络图片）、Alamofire（LivePhoto 网络下载）拆为独立 product `XXPhotoBrowserKingfisher` / `XXPhotoBrowserAlamofire`，按需引入；核心提供零依赖的系统 fallback（`XXSystemWebImageManager` / `XXSystemLivePhotoManager`）。
- **API 命名**：改为 Swift 风格，见下方「API 对照」。

## 集成（Swift Package Manager）

在 `Package.swift` 中添加依赖：

```swift
dependencies: [
    .package(url: "https://github.com/<your-account>/XXPhotoBrowser.git", from: "1.0.0")
]
```

target 依赖（核心，零第三方依赖）：

```swift
.target(name: "YourApp", dependencies: ["XXPhotoBrowser"])
```

或在 Xcode 中：`File > Add Package Dependencies...`，填入仓库地址，只勾选 `XXPhotoBrowser`。

> 库最低支持 **iOS 15**（因可选适配层所依赖的 Kingfisher 8.x / Alamofire 5.12 均要求 iOS 15）。仅引入核心时，图片加载用 `XXSystemWebImageManager`（URLSession + NSCache），LivePhoto 用 `XXSystemLivePhotoManager`，无需 Kingfisher / Alamofire。

### 可选依赖（Kingfisher / Alamofire）

包提供三个 library product，按需选择：

| Product | 说明 | 依赖 |
| --- | --- | --- |
| `XXPhotoBrowser` | 核心，零第三方依赖 | 无 |
| `XXPhotoBrowserKingfisher` | Kingfisher 图片适配（`XXKFWebImageManager`，支持 GIF / 内存缓存） | `XXPhotoBrowser` + **Kingfisher 8.x**（已验证 8.17.1） |
| `XXPhotoBrowserAlamofire` | Alamofire LivePhoto 下载适配（`XXAlamofireLivePhotoManager`） | `XXPhotoBrowser` + **Alamofire 5.12**（已验证 5.12.2） |

> 两个适配层均使用对应库的**最新版本 API**：Kingfisher 8 将 `kf.setImage` / `kf.cancelDownloadTask` 标注为 `@MainActor`，故 `XXKFWebImageManager` 整体隔离到主线程；Alamofire 5.12 使用 `AF.download(...).downloadProgress {...}.response {...}.resume()` 链式 API。

按需引入适配层：

```swift
dependencies: [
    .package(url: "https://github.com/<your-account>/XXPhotoBrowser.git", from: "1.0.0")
],
targets: [
    .target(name: "YourApp", dependencies: [
        "XXPhotoBrowser",
        "XXPhotoBrowserKingfisher",  // 可选
        "XXPhotoBrowserAlamofire"    // 可选
    ])
]
```

引入后一行启用（也可手动 `setup...Protocol`）。由于 Kingfisher 8 的 UI API 要求主线程，安装代码需在主线程上下文（UIKit 的 `viewDidLoad` 等本就在主线程）：

```swift
import XXPhotoBrowser
import XXPhotoBrowserKingfisher   // 引入后才需要
import XXPhotoBrowserAlamofire

// 在 @MainActor 上下文（如 UIViewController 的方法）中：
let configure = XXPhotoBrowserConfigure.default()
configure.useKingfisherImager()      // 切换到 Kingfisher 8（@MainActor）
configure.useAlamofireLivePhoto()    // 切换到 Alamofire 5.12
```

> **关于"可选"的说明**：核心 target 不编译、不链接 Kingfisher / Alamofire，其代码与符号完全不进入核心模块（已验证）。但 SPM 会在**包解析阶段**拉取 manifest 中声明的两个 package——这是 SPM 单仓库多 product 的机制限制，不影响核心功能，也不增加 App 体积。若需连解析阶段都完全不拉取，需把适配层拆成独立仓库（本方案未采用，以保持单一仓库集成）。

## 快速开始

```swift
import XXPhotoBrowser

// 1. 构造数据模型
var photos = [XXPhoto]()
for urlString in imageURLStrings {
    let photo = XXPhoto()
    photo.url = URL(string: urlString)
    photo.sourceImageView = sourceImageView   // 可选：用于缩放转场的来源视图
    photos.append(photo)
}

// 2. 创建浏览器
let browser = XXPhotoBrowser(photos: photos, currentIndex: index)
browser.delegate = self

// 3. 显示
browser.show(from: self)
```

也可以链式配置全局行为：

```swift
let configure = XXPhotoBrowserConfigure.default()
configure.showStyle = .zoom
// 下滑关闭只在 .zoomScale（缩小消失）/ .zoomSlide（平移消失）下生效；
// 默认 .zoom 仅单击缩放关闭，下滑手势不会触发关闭动画。
configure.hideStyle = .zoomScale
configure.isFollowSystemRotation = true
configure.maxZoomScale = 3.0

let browser = XXPhotoBrowser(photos: photos, currentIndex: index)
browser.configure = configure
browser.show(from: self)
```

> **下滑关闭失效排查**：若图片预览时下滑无法关闭，先确认 `hideStyle` 已设为 `.zoomScale` 或 `.zoomSlide`；
> 并注意图片处于放大状态（`zoomScale > 1`）时库会主动禁用下滑手势，需先双击复位。Demo 的
> `XXDemoSupport.makeConfigure()` 已默认设为 `.zoomScale`。

### 视频

```swift
let photo = XXPhoto()
photo.videoUrl = URL(string: videoURLString)
photo.videoSize = CGSize(width: 1920, height: 1080)
photo.autoPlay = true
```

视频播放使用内置的 `XXAVPlayerManager`（基于 `AVPlayer`）。

### LivePhoto

```swift
let photo = XXPhoto()
photo._isLivePhoto = true  // isLivePhoto 是只读计算属性，网络 LivePhoto 需通过此字段标记
photo.url = imageURL       // 静帧
photo.videoUrl = videoURL  // 配套视频，用于合成 LivePhoto
```

LivePhoto 的网络下载默认走零依赖的 `XXSystemLivePhotoManager`（URLSession）；引入 `XXPhotoBrowserAlamofire` 后调用 `configure.useAlamofireLivePhoto()` 才会切换到 Alamofire 5.12。

### 自定义加载 / 播放器

通过 configure 替换协议实现：

```swift
configure.setupWebImageProtocol(myWebImageManager)      // XXWebImageProtocol
configure.setupVideoPlayerProtocol(myVideoPlayerManager) // XXVideoPlayerProtocol
configure.setupLivePhotoProtocol(myLivePhotoManager)      // XXLivePhotoProtocol
configure.setupCoverProtocol(myCoverView)                 // XXCoverViewProtocol
configure.setupVideoProgressProtocol(myProgressView)      // XXProgressViewProtocol
```

自定义遮罩视图布局：

```swift
browser.setupCoverViews([myCoverView]) { browser, frame in
    myCoverView.frame = frame
}
```

### 代理

遵循 `XXPhotoBrowserDelegate`，所有方法都有默认空实现，按需重写：

```swift
extension ViewController: XXPhotoBrowserDelegate {
    func photoBrowser(_ browser: XXPhotoBrowser, didChangedIndex index: Int) {
        print("当前页：\(index)")
    }

    func photoBrowser(_ browser: XXPhotoBrowser, onSaveBtnClick index: Int, image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
    }

    func photoBrowser(_ browser: XXPhotoBrowser, loadFailedAtIndex index: Int, error: Error) {
        print("加载失败：\(error)")
    }
}
```

## API 对照（OC → Swift）

| Objective-C | Swift |
| --- | --- |
| `+defaultConfig` | `XXPhotoBrowserConfigure.default()` |
| `+photoBrowserWithPhotos:currentIndex:` | `XXPhotoBrowser(photos:currentIndex:)` / `photoBrowser(with:currentIndex:)` |
| `showFromVC:` | `show(from:)` |
| `selectedPhotoWithIndex:animated:` | `selectedPhoto(withIndex:animated:)` |
| `removePhotoAtIndex:` | `removePhoto(at:)` |
| `resetPhotoBrowserWithPhotos:` | `resetPhotoBrowser(with:)` |
| `setupWebImageProtocol:` | `setupWebImageProtocol(_:)`（在 configure 上） |
| `XXPhotoBrowserDelegate` 各方法 | `photoBrowser(_:xxx:)`，统一带 `browser` 首参 |

## GK → XX 重命名与兼容

所有文件名、类型名、协议名、枚举名、闭包别名、全局函数与 `gk_` 前缀方法均已重命名为 `XX` / `xx_`（例如 `GKPhotoBrowser` → `XXPhotoBrowser`、`gk_play()` → `xx_play()`、`gk_photo_live@2x.png` → `xx_photo_live@2x.png`）。

为方便迁移，核心库与两个适配层都提供了旧名兼容层（`@available(deprecated, renamed:)`）：

```swift
let browser = GKPhotoBrowser(photos: photos, currentIndex: 0)  // 可用，但产生 deprecation 警告
let configure = GKPhotoBrowserConfigure.default()
```

新代码请统一使用 `XX` 前缀。以下符号因在 Swift 版本中本就是内部实现，未提供旧名别名：`XXSliderView`、`XXSystemWebImageManager`、`XXSystemLivePhotoManager`、`XXDeviceUtils`。

## Demo 工程

`XXPhotoBrowserDemo/` 是一个纯 Swift / UIKit 的 iOS App 工程（最低 iOS 15），通过本地 SPM 依赖接入本仓库，包含四个示例：

- 本地图片：从 `UIImageView` 缩放转场打开，演示视图复用
- 网络图片：Kingfisher 适配层 + 原图切换
- 视频播放：系统 `AVPlayer` + 进度条
- LivePhoto：通过 `PHPickerViewController` 从相册选择 LivePhoto

打开 `XXPhotoBrowserDemo/XXPhotoBrowserDemo.xcworkspace` 后直接 Run；命令行构建：

```bash
xcodebuild -project XXPhotoBrowserDemo.xcodeproj \
  -scheme XXPhotoBrowserDemo \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

## 目录结构

```
Package.swift
Sources/
  XXPhotoBrowser/               # 核心 target（零第三方依赖）
    Resources/                  # 图片、metadata.mov、PrivacyInfo.xcprivacy
  XXPhotoBrowserKingfisher/     # 可选 target（Kingfisher 8 适配层）
  XXPhotoBrowserAlamofire/      # 可选 target（Alamofire 5.12 适配层）
XXPhotoBrowserDemo/             # Swift / UIKit Demo 工程（iOS 15+）
```

仓库中已无 Objective-C 源码、podspec、Pods 目录或 OC Demo。

## 编译验证

由于本机 git 全局代理可能失效，验证构建时可通过环境变量注入可用代理：

```bash
export GIT_CONFIG_COUNT=2
export GIT_CONFIG_KEY_0=http.proxy && export GIT_CONFIG_VALUE_0=http://<proxy>:<port>
export GIT_CONFIG_KEY_1=https.proxy && export GIT_CONFIG_VALUE_1=http://<proxy>:<port>

SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
swift build --disable-sandbox \
  --triple arm64-apple-ios15.0-simulator \
  -Xswiftc -sdk -Xswiftc "$SDK" \
  -Xswiftc -target -Xswiftc arm64-apple-ios15.0-simulator
```

若 xcodebuild 解析本地 SPM 依赖时报 `sandbox-exec: sandbox_apply: Operation not permitted`（嵌套沙箱环境），追加：

```bash
-IDEPackageSupportDisableManifestSandbox=1 \
-IDEPackageSupportDisablePluginExecutionSandbox=1
```
