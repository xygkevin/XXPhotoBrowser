//
//  XXPhotoBrowserConfigure.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 浏览器配置
//

import Foundation
import UIKit

open class XXPhotoBrowserConfigure: NSObject {

    /// 使用默认配置（替代 OC 的 +defaultConfig / NS_SWIFT_NAME(default())）
    public static func `default`() -> XXPhotoBrowserConfigure {
        XXPhotoBrowserConfigure()
    }

    /// 显示方式，默认 .zoom
    public var showStyle: XXPhotoBrowserShowStyle = .zoom
    /// 隐藏方式，默认 .zoom
    public var hideStyle: XXPhotoBrowserHideStyle = .zoom
    /// 图片加载方式，默认 .indeterminate
    public var loadStyle: XXPhotoBrowserLoadStyle = .indeterminate
    /// 原图加载方式，默认 .indeterminate
    public var originLoadStyle: XXPhotoBrowserLoadStyle = .indeterminate
    /// 图片加载失败显示方式，默认 .onlyText
    public var failStyle: XXPhotoBrowserFailStyle = .onlyText

    /// 是否跟随系统旋转，默认 false
    public var isFollowSystemRotation = false
    /// 是否显示状态栏，默认 false
    public var isStatusBarShow = false
    /// 滑动隐藏时是否显示状态栏，默认 true
    public var isShowStatusBarWhenPan = true
    /// 状态栏样式，默认 .lightContent
    public var statusBarStyle: UIStatusBarStyle = .lightContent
    /// 是否禁止屏幕旋转监测
    public var isScreenRotateDisabled = false
    /// 是否禁用默认单击事件
    public var isSingleTapDisabled = false
    /// 是否禁用双击事件
    public var isDoubleTapDisabled = false
    /// 是否禁用双击放大缩小
    public var isDoubleTapZoomDisabled = false
    /// 滑动消失时是否隐藏原来的视图：默认 true
    public var isHideSourceView = true
    /// 滑动切换图片时，是否恢复上（下）一张图片的缩放程度，默认 false
    public var isResumePhotoZoom = false
    /// 横屏时是否充满屏幕宽度，默认 true
    public var isFullWidthForLandScape = true
    /// 是否适配安全区域，默认 false
    public var isAdaptiveSafeArea = false
    /// 是否禁止上滑消失，默认 false
    public var isUpSlideDismissDisabled = false

    /// 缩放消失时的进度阈值，默认 0.2
    public var scaleDismissProgressThreshold: CGFloat = 0.2
    /// 平移消失时的距离阈值，默认 200
    public var slideDismissDistanceThreshold: CGFloat = 200
    /// 平移消失时的速度阈值，默认 500
    public var slideDismissVelocityThreshold: CGFloat = 500
    /// 图片最大放大倍数，默认 2.0
    public var maxZoomScale: CGFloat = 2.0
    /// 双击放大倍数，默认 maxZoomScale
    public var doubleZoomScale: CGFloat {
        didSet {
            if doubleZoomScale > maxZoomScale { doubleZoomScale = maxZoomScale }
        }
    }
    /// 图片间距，默认 10
    public var photoViewPadding: CGFloat = 10
    /// 动画时间，默认 0.3
    public var animDuration: TimeInterval = 0.3
    /// 浏览器背景（默认黑色）
    public var bgColor: UIColor?

    /// 是否添加导航控制器，默认 false
    public var isNeedNavigationController = false
    /// 是否启用滑动返回手势处理
    public var isPopGestureEnabled = false

    /// cover管理类（readonly）
    public private(set) var cover: (any XXCoverViewProtocol)?
    /// 是否隐藏countLabel，默认 false
    public var hidesCountLabel = false
    /// 是否隐藏pageControl，默认 false
    public var hidesPageControl = false
    /// 是否隐藏saveBtn，默认 true
    public var hidesSavedBtn = true

    /// 图片加载类（readonly）
    public private(set) var imager: (any XXWebImageProtocol)?
    /// 加载失败时显示的文字或图片
    public var failureText: String?
    public var failureImage: UIImage?
    /// 浏览器消失时是否清除缓存，默认 false
    public var isClearMemoryWhenDisappear = false
    /// 视图重用时是否清除对应url的缓存，默认 false
    public var isClearMemoryWhenViewReuse = false

    /// 视频播放处理（readonly）
    public private(set) var player: (any XXVideoPlayerProtocol)?
    /// 视频加载方式，默认 .indeterminate
    public var videoLoadStyle: XXPhotoBrowserLoadStyle = .indeterminate
    /// 视频播放失败显示方式，默认 .onlyText
    public var videoFailStyle: XXPhotoBrowserFailStyle = .onlyText
    /// 视频暂停或停止时是否显示播放图标，默认 true
    public var isShowPlayImage = true
    /// 视频暂停或停止时显示的播放图
    public var videoPlayImage: UIImage?
    /// 视频是否静音播放，默认 false
    public var isVideoMutedPlay = false
    /// 视频播放结束后是否自动重播，默认 true
    public var isVideoReplay = true
    /// 拖拽消失时是否暂停播放，默认 true
    public var isVideoPausedWhenDragged = true
    /// 左右滑动开始时是否暂停播放视频，默认 false
    public var isVideoPausedWhenScrollBegan = false
    /// 视频是否禁止缩放
    public var isVideoZoomDisabled = false
    /// 视频播放失败显示的文字或图片
    public var videoFailureText: String?
    public var videoFailureImage: UIImage?

    /// 进度处理（readonly）
    public private(set) var progress: (any XXProgressViewProtocol)?
    /// 是否隐藏视频进度视图，默认 false
    public var isHideProgressView = false

    /// livePhoto处理（readonly）
    public private(set) var livePhoto: (any XXLivePhotoProtocol)?
    /// livePhoto加载方式，默认 .determinateSector
    public var liveLoadStyle: XXPhotoBrowserLoadStyle = .determinateSector
    /// 拖拽消失时是否暂停播放livePhoto，默认 true
    public var isLivePhotoPausedWhenDragged = true
    /// 左右滑动开始时是否暂停播放livePhoto，默认 false
    public var isLivePhotoPausedWhenScrollBegan = false
    /// livePhoto是否静音播放，默认 false
    public var isLivePhotoMutedPlay = false
    /// 是否显示livePhoto标识，默认 false
    public var isShowLivePhotoMark = false
    /// livePhoto是否支持长按播放，默认 true
    public var isLivePhotoLongPressPlay = true
    /// 是否清理livePhoto缓存，默认 true
    public var isClearMemoryForLivePhoto = true
    /// 相册livePhoto目标尺寸，默认屏幕尺寸的2倍
    public var liveTargetSize: CGSize

    /// 记录fromVC
    public weak var fromVC: UIViewController?

    /// 是否是push操作（readonly）
    public var isPush: Bool {
        showStyle == .push || showStyle == .pushZoom
    }

    public override init() {
        self.doubleZoomScale = 2.0
        self.liveTargetSize = CGSize(width: UIScreen.main.bounds.width * 2,
                                     height: UIScreen.main.bounds.height * 2)
        super.init()
        initialize()
    }

    deinit {
        destory()
    }

    private func initialize() {
        isStatusBarShow = false
        isShowStatusBarWhenPan = true
        statusBarStyle = .lightContent
        isHideSourceView = true
        isFullWidthForLandScape = true
        maxZoomScale = 2.0
        doubleZoomScale = maxZoomScale
        animDuration = 0.3
        photoViewPadding = 10
        hidesSavedBtn = true
        isVideoReplay = true
        isVideoPausedWhenDragged = true
        isLivePhotoPausedWhenDragged = true
        isClearMemoryForLivePhoto = true
        isLivePhotoLongPressPlay = true
        scaleDismissProgressThreshold = 0.2
        slideDismissDistanceThreshold = 200
        slideDismissVelocityThreshold = 500

        let size = UIScreen.main.bounds.size
        liveTargetSize = CGSize(width: size.width * 2, height: size.height * 2)

        showStyle = .zoom
        hideStyle = .zoom
        loadStyle = .indeterminate
        originLoadStyle = .indeterminate
        failStyle = .onlyText

        isShowPlayImage = true
        videoLoadStyle = .indeterminate
        videoFailStyle = .onlyText
        liveLoadStyle = .determinateSector

        loadManagerIfExist()
    }

    /// 装载核心默认实现（零第三方依赖）。
    /// 如需 Kingfisher / Alamofire 实现，引入对应可选 product 后调用
    /// `useKingfisherImager()` / `useAlamofireLivePhoto()`，或手动 setup 协议。
    private func loadManagerIfExist() {
        cover = XXDefaultCoverView()
        imager = XXSystemWebImageManager()
        player = XXAVPlayerManager()
        progress = XXProgressView()
        livePhoto = XXSystemLivePhotoManager()
    }

    public func setupCoverProtocol(_ protocol: (any XXCoverViewProtocol)?) {
        cover = `protocol`
    }

    public func setupWebImageProtocol(_ protocol: (any XXWebImageProtocol)?) {
        imager = `protocol`
    }

    public func setupVideoPlayerProtocol(_ protocol: (any XXVideoPlayerProtocol)?) {
        player = `protocol`
    }

    public func setupVideoProgressProtocol(_ protocol: (any XXProgressViewProtocol)?) {
        progress = `protocol`
    }

    public func setupLivePhotoProtocol(_ protocol: (any XXLivePhotoProtocol)?) {
        livePhoto = `protocol`
    }

    /// 隐藏
    public func didDisappear() {
        if isClearMemoryWhenDisappear { imager?.clearMemory() }
        destory()
    }

    private func destory() {
        cover = nil
        imager = nil
        player?.xx_stop()
        player = nil
        progress = nil
        livePhoto?.xx_stop()
        livePhoto = nil
    }
}
