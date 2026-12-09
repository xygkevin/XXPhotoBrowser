//
//  XXProtocols.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 所有 Protocol（图片/视频/LivePhoto/进度/Cover）
//

import Foundation
import UIKit
import Photos
import PhotosUI

// MARK: - XXWebImageProtocol

@preconcurrency public protocol XXWebImageProtocol: AnyObject {
    var browser: XXPhotoBrowser? { get set }

    /// 设置 imageView 类
    func imageViewClass() -> UIImageView.Type

    /// 为 imageView 设置图片
    func setImageFor(_ imageView: UIImageView?,
                     url: URL?,
                     placeholderImage: UIImage?,
                     progress progressBlock: XXWebImageProgressBlock?,
                     completion completionBlock: XXWebImageCompletionBlock?)

    /// 取消 imageView 的图片请求
    func cancelImageRequest(with imageView: UIImageView?)

    /// 根据 url 从内存中获取图片
    func imageFromMemory(for url: URL?) -> UIImage?

    // MARK: 可选

    /// 当前对应的数据模型
    var photo: XXPhoto? { get set }

    /// 根据 data 获取 image 对象
    func image(with data: Data?) -> UIImage?

    /// 根据 url 清除内存
    func clearMemory(for url: URL?)

    /// 清理内存
    func clearMemory()
}

// 为可选方法提供默认实现
public extension XXWebImageProtocol {
    var photo: XXPhoto? { get { nil } set {} }
    func image(with data: Data?) -> UIImage? { nil }
    func clearMemory(for url: URL?) {}
    func clearMemory() {}
}

// MARK: - XXVideoPlayerProtocol

public protocol XXVideoPlayerProtocol: AnyObject {
    var browser: XXPhotoBrowser? { get set }
    var videoPlayView: UIView? { get set }
    var coverImage: UIImage? { get set }
    var assetURL: URL? { get set }

    var isPlaying: Bool { get }
    var currentTime: TimeInterval { get }
    var totalTime: TimeInterval { get }
    var status: XXVideoPlayerStatus { get }

    var playerStatusChange: ((_ mgr: XXVideoPlayerProtocol, _ status: XXVideoPlayerStatus) -> Void)? { get set }
    var playerPlayTimeChange: ((_ mgr: XXVideoPlayerProtocol, _ currentTime: TimeInterval, _ totalTime: TimeInterval) -> Void)? { get set }
    var playerGetVideoSize: ((_ mgr: XXVideoPlayerProtocol, _ size: CGSize) -> Void)? { get set }

    var error: Error? { get set }

    /// 准备视频资源
    func xx_prepareToPlay()
    /// 播放
    func xx_play()
    /// 重播
    func xx_replay()
    /// 暂停
    func xx_pause()
    /// 停止
    func xx_stop()
    /// seek
    func xx_seekToTime(_ time: TimeInterval, completionHandler: ((Bool) -> Void)?)
    /// 更新布局
    func xx_updateFrame(_ frame: CGRect)
    /// 静音
    func xx_setMute(_ mute: Bool)

    // MARK: 可选
    var photo: XXPhoto? { get set }
}

public extension XXVideoPlayerProtocol {
    var photo: XXPhoto? { get { nil } set {} }
}

// MARK: - XXLivePhotoProtocol

@preconcurrency public protocol XXLivePhotoProtocol: AnyObject {
    var browser: XXPhotoBrowser? { get set }
    var livePhotoView: PHLivePhotoView? { get set }
    var isPlaying: Bool { get set }
    var liveStatusChanged: ((_ mgr: XXLivePhotoProtocol, _ status: XXLivePlayStatus) -> Void)? { get set }

    /// 加载 livePhoto
    func loadLivePhoto(with photo: XXPhoto,
                       targetSize: CGSize,
                       progressBlock: ((Float) -> Void)?,
                       completion: ((Bool) -> Void)?)

    func xx_play()
    func xx_stop()
    func xx_updateFrame(_ frame: CGRect)
    func xx_setMute(_ mute: Bool)

    // MARK: 可选
    var photo: XXPhoto? { get set }
    func xx_clear()
}

public extension XXLivePhotoProtocol {
    var photo: XXPhoto? { get { nil } set {} }
    func xx_clear() {}
}

// MARK: - XXProgressViewProtocol

public protocol XXProgressViewProtocol: AnyObject {
    var browser: XXPhotoBrowser? { get set }
    var progressView: UIView? { get set }

    // MARK: 可选
    var photo: XXPhoto? { get set }
    func updatePlayStatus(_ status: XXVideoPlayerStatus)
    func updateCurrentTime(_ currentTime: TimeInterval, totalTime: TimeInterval)
    func updateLayout(with frame: CGRect)
}

public extension XXProgressViewProtocol {
    var photo: XXPhoto? { get { nil } set {} }
    func updatePlayStatus(_ status: XXVideoPlayerStatus) {}
    func updateCurrentTime(_ currentTime: TimeInterval, totalTime: TimeInterval) {}
    func updateLayout(with frame: CGRect) {}
}

// MARK: - XXCoverViewProtocol

public protocol XXCoverViewProtocol: AnyObject {
    var browser: XXPhotoBrowser? { get set }

    /// 添加子视图
    func addCover(to view: UIView?)
    /// 更新子视图 frame
    func updateLayout(with frame: CGRect)

    // MARK: 可选
    var photo: XXPhoto? { get set }
    /// 更新索引
    func updateCover(withCount count: Int, index: Int)
    /// 更新子视图内容
    func updateCover(with photo: XXPhoto?)
}

public extension XXCoverViewProtocol {
    var photo: XXPhoto? { get { nil } set {} }
    func updateCover(withCount count: Int, index: Int) {}
    func updateCover(with photo: XXPhoto?) {}
}

// MARK: - XXPhotoViewDelegate

public protocol XXPhotoViewDelegate: AnyObject {
    /// 缩放结束
    func photoView(_ photoView: XXPhotoView, zoomEndedWithScale scale: CGFloat)
    /// 加载失败
    func photoView(_ photoView: XXPhotoView, loadFailedWithError error: Error)
    /// 加载进度，isOriginImage：是否是原图
    func photoView(_ photoView: XXPhotoView, loadProgress progress: Float, isOriginImage: Bool)
    /// 视频加载
    func photoView(_ photoView: XXPhotoView, loadStart isStart: Bool, success: Bool)
}

// MARK: - XXPhotoGestureDelegate

public protocol XXPhotoGestureDelegate: AnyObject {
    func browserWillDisappear()
    func browserCancelDisappear()
    func browserDidDisappear()
}

// MARK: - XXPhotoRotationDelegate

public protocol XXPhotoRotationDelegate: AnyObject {
    func willRotation(_ isLandscape: Bool)
    func didRotation(_ isLandscape: Bool)
}

// MARK: - XXSliderViewDelegate (内置 Slider)

protocol XXSliderViewDelegate: AnyObject {
    func sliderView(_ sliderView: XXSliderView, touchBegan value: Float)
    func sliderView(_ sliderView: XXSliderView, touchEnded value: Float)
    func sliderView(_ sliderView: XXSliderView, valueChanged value: Float)
    func sliderView(_ sliderView: XXSliderView, tapped value: Float)
}

extension XXSliderViewDelegate {
    func sliderView(_ sliderView: XXSliderView, touchBegan value: Float) {}
    func sliderView(_ sliderView: XXSliderView, touchEnded value: Float) {}
    func sliderView(_ sliderView: XXSliderView, valueChanged value: Float) {}
    func sliderView(_ sliderView: XXSliderView, tapped value: Float) {}
}
