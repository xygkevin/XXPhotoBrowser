//
//  XXPhoto.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 图片/视频数据模型
//

import Foundation
import UIKit
import Photos
import AVFoundation

open class XXPhoto: NSObject {

    /// 图片地址
    public var url: URL?
    /// 原图地址
    public var originUrl: URL?
    /// 来源imageView
    public weak var sourceImageView: UIImageView?
    /// 来源frame
    public var sourceFrame: CGRect = .zero
    /// 图片(静态)
    public var image: UIImage?
    /// 相册图片资源
    public var imageAsset: PHAsset?
    /// 占位图
    public var placeholderImage: UIImage?
    /// 额外信息
    public var extraInfo: Any?

    // MARK: 视频
    /// 视频地址
    public var videoUrl: URL?
    /// 视频相册资源
    public var videoAsset: PHAsset?
    /// 视频尺寸
    public var videoSize: CGSize = .zero
    /// 是否是视频
    public var isVideo: Bool {
        !isLivePhoto && (videoUrl != nil || videoAsset != nil)
    }
    /// 是否自动播放视频，默认 true
    public var autoPlay = true

    // MARK: LivePhoto
    /// 是否是livePhoto，网络livePhoto需从外部传入
    public var isLivePhoto: Bool {
        if let asset = imageAsset {
            return asset.mediaSubtypes.contains(.photoLive)
        }
        return _isLivePhoto
    }
    public var _isLivePhoto = false

    // MARK: 内部状态
    public var finished = false
    public var originFinished = false
    public var failed = false
    public var isZooming = false
    public var zoomRect: CGRect = .zero
    public var zoomScale: CGFloat = 0
    public var zoomOffset: CGPoint = .zero
    public var offset: CGPoint = .zero
    public var isVideoPrepared = false
    public var isVideoClicked = false

    private var imageRequestID: PHImageRequestID = 0
    private var videoRequestID: PHImageRequestID = 0

    public override init() {
        super.init()
        self.autoPlay = true
    }

    /// 根据相册资源获取图片
    public func getImage(_ completion: XXPhotoImageCompletion?) {
        guard let asset = imageAsset else {
            completion?(nil, nil, XXPhotoBrowserError.noImageAsset.nsError)
            return
        }
        if imageRequestID != 0 {
            PHImageManager.default().cancelImageRequest(imageRequestID)
            imageRequestID = 0
        }

        if asset.mediaType == .image {
            let filename = asset.value(forKey: "filename") as? String ?? ""
            if filename.hasSuffix("GIF") {
                imageRequestID = loadImageData(with: asset) { [weak self] data, error in
                    DispatchQueue.main.async {
                        self?.imageRequestID = 0
                        completion?(data, nil, error)
                    }
                }
            } else {
                let width = UIScreen.main.bounds.width * 2
                imageRequestID = loadImage(with: asset, photoWidth: width) { [weak self] image, error in
                    DispatchQueue.main.async {
                        self?.imageRequestID = 0
                        completion?(nil, image, error)
                    }
                }
            }
        } else {
            completion?(nil, nil, XXPhotoBrowserError.notImageAsset.nsError)
        }
    }

    /// 根据相册资源获取视频
    public func getVideo(_ completion: XXPhotoVideoCompletion?) {
        guard isVideo else {
            completion?(nil, XXPhotoBrowserError.notVideoAsset.nsError)
            return
        }
        if videoRequestID != 0 {
            PHImageManager.default().cancelImageRequest(videoRequestID)
            videoRequestID = 0
        }

        if let asset = videoAsset, asset.mediaType == .video {
            videoRequestID = loadVideo(with: asset) { [weak self] url, error in
                DispatchQueue.main.async {
                    self?.videoUrl = url
                    self?.videoRequestID = 0
                    completion?(url, error)
                }
            }
        } else if let url = videoUrl {
            completion?(url, nil)
        } else {
            completion?(nil, XXPhotoBrowserError.noVideoAsset.nsError)
        }
    }

    // MARK: - Private

    private func loadImageData(with asset: PHAsset,
                               completion: @escaping (Data?, Error?) -> Void) -> PHImageRequestID {
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.resizeMode = .fast
        options.deliveryMode = .opportunistic
        options.isSynchronous = true

        return PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, _, info in
            let error = info?[PHImageErrorKey] as? Error
            let cancelled = (info?[PHImageCancelledKey] as? Bool) ?? false
            let degraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
            if !cancelled && error == nil && !degraded, let data {
                completion(data, nil)
            } else {
                completion(nil, error)
            }
        }
    }

    private func loadImage(with asset: PHAsset, photoWidth: CGFloat,
                           completion: @escaping (UIImage?, Error?) -> Void) -> PHImageRequestID {
        var scale: CGFloat = 2.0
        if UIScreen.main.bounds.width > 700 { scale = 1.5 }
        let aspectRatio = CGFloat(asset.pixelWidth) / CGFloat(asset.pixelHeight)
        var pixelWidth = photoWidth * scale
        if aspectRatio > 1.8 { pixelWidth *= aspectRatio }
        if aspectRatio < 0.2 { pixelWidth *= 0.5 }
        let pixelHeight = pixelWidth / aspectRatio
        let imageSize = CGSize(width: pixelWidth, height: pixelHeight)

        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.resizeMode = .fast
        options.deliveryMode = .opportunistic
        options.isSynchronous = true

        return PHImageManager.default().requestImage(for: asset, targetSize: imageSize,
                                                    contentMode: .aspectFill, options: options) { result, info in
            let error = info?[PHImageErrorKey] as? Error
            let cancelled = (info?[PHImageCancelledKey] as? Bool) ?? false
            if !cancelled, let result {
                completion(result, nil)
            }
            let inCloud = (info?[PHImageResultIsInCloudKey] as? Bool) ?? false
            if inCloud && result == nil {
                let cloudOptions = PHImageRequestOptions()
                cloudOptions.isNetworkAccessAllowed = true
                cloudOptions.resizeMode = .fast
                _ = PHImageManager.default().requestImageDataAndOrientation(for: asset, options: cloudOptions) { data, _, _, info in
                    let img = data.flatMap { UIImage(data: $0) }
                    if let img {
                        completion(img, nil)
                    } else {
                        completion(nil, info?[PHImageErrorKey] as? Error)
                    }
                }
            } else if result == nil, let error {
                completion(nil, error)
            }
        }
    }

    private func loadVideo(with asset: PHAsset,
                           completion: @escaping (URL?, Error?) -> Void) -> PHImageRequestID {
        let options = PHVideoRequestOptions()
        options.isNetworkAccessAllowed = true
        return PHImageManager.default().requestPlayerItem(forVideo: asset, options: options) { playerItem, info in
            let urlAsset = playerItem?.asset as? AVURLAsset
            let error = info?[PHImageErrorKey] as? Error
            if error != nil && urlAsset == nil {
                completion(nil, error)
            } else {
                completion(urlAsset?.url, nil)
            }
        }
    }
}
