//
//  XXLegacyNames.swift
//  XXPhotoBrowser
//
//  旧 GK 前缀的兼容层：从 GKPhotoBrowser 迁移到 XXPhotoBrowser 时，
//  原有公开类型/函数仍可编译使用，但会被标记为 deprecated。
//  新代码请统一使用 XX 前缀。
//

import Foundation
import UIKit

// MARK: - 类型别名（旧名 -> 新名）

@available(*, deprecated, renamed: "XXPhotoBrowser")
public typealias GKPhotoBrowser = XXPhotoBrowser

@available(*, deprecated, renamed: "XXPhoto")
public typealias GKPhoto = XXPhoto

@available(*, deprecated, renamed: "XXPhotoBrowserConfigure")
public typealias GKPhotoBrowserConfigure = XXPhotoBrowserConfigure

@available(*, deprecated, renamed: "XXPhotoBrowserDelegate")
public typealias GKPhotoBrowserDelegate = XXPhotoBrowserDelegate

@available(*, deprecated, renamed: "XXPhotoBrowserHandler")
public typealias GKPhotoBrowserHandler = XXPhotoBrowserHandler

@available(*, deprecated, renamed: "XXPhotoGestureHandler")
public typealias GKPhotoGestureHandler = XXPhotoGestureHandler

@available(*, deprecated, renamed: "XXPhotoRotationHandler")
public typealias GKPhotoRotationHandler = XXPhotoRotationHandler

@available(*, deprecated, renamed: "XXPhotoView")
public typealias GKPhotoView = XXPhotoView

@available(*, deprecated, renamed: "XXAVPlayerManager")
public typealias GKAVPlayerManager = XXAVPlayerManager

@available(*, deprecated, renamed: "XXLoadingView")
public typealias GKLoadingView = XXLoadingView

@available(*, deprecated, renamed: "XXProgressView")
public typealias GKProgressView = XXProgressView

@available(*, deprecated, renamed: "XXDefaultCoverView")
public typealias GKDefaultCoverView = XXDefaultCoverView

@available(*, deprecated, renamed: "XXLivePhotoManager")
public typealias GKLivePhotoManager = XXLivePhotoManager

@available(*, deprecated, renamed: "XXPanBackScrollView")
public typealias GKPanBackScrollView = XXPanBackScrollView

@available(*, deprecated, renamed: "XXPanGestureRecognizer")
public typealias GKPanGestureRecognizer = XXPanGestureRecognizer

// 协议

@available(*, deprecated, renamed: "XXWebImageProtocol")
public typealias GKWebImageProtocol = XXWebImageProtocol

@available(*, deprecated, renamed: "XXVideoPlayerProtocol")
public typealias GKVideoPlayerProtocol = XXVideoPlayerProtocol

@available(*, deprecated, renamed: "XXLivePhotoProtocol")
public typealias GKLivePhotoProtocol = XXLivePhotoProtocol

@available(*, deprecated, renamed: "XXProgressViewProtocol")
public typealias GKProgressViewProtocol = XXProgressViewProtocol

@available(*, deprecated, renamed: "XXCoverViewProtocol")
public typealias GKCoverViewProtocol = XXCoverViewProtocol

@available(*, deprecated, renamed: "XXPhotoViewDelegate")
public typealias GKPhotoViewDelegate = XXPhotoViewDelegate

@available(*, deprecated, renamed: "XXPhotoGestureDelegate")
public typealias GKPhotoGestureDelegate = XXPhotoGestureDelegate

@available(*, deprecated, renamed: "XXPhotoRotationDelegate")
public typealias GKPhotoRotationDelegate = XXPhotoRotationDelegate

// 枚举与错误

@available(*, deprecated, renamed: "XXPhotoBrowserShowStyle")
public typealias GKPhotoBrowserShowStyle = XXPhotoBrowserShowStyle

@available(*, deprecated, renamed: "XXPhotoBrowserHideStyle")
public typealias GKPhotoBrowserHideStyle = XXPhotoBrowserHideStyle

@available(*, deprecated, renamed: "XXPhotoBrowserLoadStyle")
public typealias GKPhotoBrowserLoadStyle = XXPhotoBrowserLoadStyle

@available(*, deprecated, renamed: "XXPhotoBrowserFailStyle")
public typealias GKPhotoBrowserFailStyle = XXPhotoBrowserFailStyle

@available(*, deprecated, renamed: "XXVideoPlayerStatus")
public typealias GKVideoPlayerStatus = XXVideoPlayerStatus

@available(*, deprecated, renamed: "XXLivePlayStatus")
public typealias GKLivePlayStatus = XXLivePlayStatus

@available(*, deprecated, renamed: "XXLoadingStyle")
public typealias GKLoadingStyle = XXLoadingStyle

@available(*, deprecated, renamed: "XXPhotoBrowserError")
public typealias GKPhotoBrowserError = XXPhotoBrowserError

// 闭包类型别名

@available(*, deprecated, renamed: "XXWebImageProgressBlock")
public typealias GKWebImageProgressBlock = XXWebImageProgressBlock

@available(*, deprecated, renamed: "XXWebImageCompletionBlock")
public typealias GKWebImageCompletionBlock = XXWebImageCompletionBlock

@available(*, deprecated, renamed: "XXPhotoImageCompletion")
public typealias GKPhotoImageCompletion = XXPhotoImageCompletion

@available(*, deprecated, renamed: "XXPhotoVideoCompletion")
public typealias GKPhotoVideoCompletion = XXPhotoVideoCompletion

// MARK: - 全局函数

@available(*, deprecated, renamed: "XXIsiPhoneX()")
public func GKIsiPhoneX() -> Bool { XXIsiPhoneX() }

@available(*, deprecated, renamed: "XXSafeTopSpace()")
public func GKSafeTopSpace() -> CGFloat { XXSafeTopSpace() }

@available(*, deprecated, renamed: "XXSafeBottomSpace()")
public func GKSafeBottomSpace() -> CGFloat { XXSafeBottomSpace() }

@available(*, deprecated, renamed: "XXPhotoBrowserImage(_:)")
public func GKPhotoBrowserImage(_ name: String) -> UIImage? { XXPhotoBrowserImage(name) }

// MARK: - 旧 gk_ 成员转发

public extension UIDevice {
    @available(*, deprecated, renamed: "xx_safeAreaInsets()")
    static func gk_safeAreaInsets() -> UIEdgeInsets { xx_safeAreaInsets() }

    @available(*, deprecated, renamed: "xx_safeAreaTop()")
    static func gk_safeAreaTop() -> CGFloat { xx_safeAreaTop() }

    @available(*, deprecated, renamed: "xx_safeAreaBottom()")
    static func gk_safeAreaBottom() -> CGFloat { xx_safeAreaBottom() }

    @available(*, deprecated, renamed: "xx_statusBarFrame()")
    static func gk_statusBarFrame() -> CGRect { xx_statusBarFrame() }

    @available(*, deprecated, renamed: "xx_isMac()")
    static func gk_isMac() -> Bool { xx_isMac() }

    @available(*, deprecated, renamed: "xx_getKeyWindow()")
    static func gk_getKeyWindow() -> UIWindow? { xx_getKeyWindow() }

    @available(*, deprecated, renamed: "xx_isNotchedScreen()")
    static func gk_isNotchedScreen() -> Bool { xx_isNotchedScreen() }
}

public extension UIImage {
    @available(*, deprecated, renamed: "xxbrowser_imageNamed(_:)")
    static func gkbrowser_imageNamed(_ name: String) -> UIImage? { xxbrowser_imageNamed(name) }
}

public extension UIScrollView {
    @available(*, deprecated, renamed: "xx_gestureHandleEnabled")
    var gk_gestureHandleEnabled: Bool {
        get { xx_gestureHandleEnabled }
        set { xx_gestureHandleEnabled = newValue }
    }
}

public extension String {
    @available(*, deprecated, renamed: "xx_sha256")
    var gk_md5: String { xx_sha256 }
}

// MARK: - 旧播放器协议方法名

public extension XXVideoPlayerProtocol {
    @available(*, deprecated, renamed: "xx_prepareToPlay()")
    func gk_prepareToPlay() { xx_prepareToPlay() }

    @available(*, deprecated, renamed: "xx_play()")
    func gk_play() { xx_play() }

    @available(*, deprecated, renamed: "xx_replay()")
    func gk_replay() { xx_replay() }

    @available(*, deprecated, renamed: "xx_pause()")
    func gk_pause() { xx_pause() }

    @available(*, deprecated, renamed: "xx_stop()")
    func gk_stop() { xx_stop() }

    @available(*, deprecated, renamed: "xx_seekToTime(_:completionHandler:)")
    func gk_seekToTime(_ time: TimeInterval, completionHandler: ((Bool) -> Void)?) {
        xx_seekToTime(time, completionHandler: completionHandler)
    }

    @available(*, deprecated, renamed: "xx_updateFrame(_:)")
    func gk_updateFrame(_ frame: CGRect) { xx_updateFrame(frame) }

    @available(*, deprecated, renamed: "xx_setMute(_:)")
    func gk_setMute(_ mute: Bool) { xx_setMute(mute) }
}

public extension XXLivePhotoProtocol {
    @available(*, deprecated, renamed: "xx_play()")
    func gk_play() { xx_play() }

    @available(*, deprecated, renamed: "xx_stop()")
    func gk_stop() { xx_stop() }

    @available(*, deprecated, renamed: "xx_updateFrame(_:)")
    func gk_updateFrame(_ frame: CGRect) { xx_updateFrame(frame) }

    @available(*, deprecated, renamed: "xx_setMute(_:)")
    func gk_setMute(_ mute: Bool) { xx_setMute(mute) }

    @available(*, deprecated, renamed: "xx_clear()")
    func gk_clear() { xx_clear() }
}
