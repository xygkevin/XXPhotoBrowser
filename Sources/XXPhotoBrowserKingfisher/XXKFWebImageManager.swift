//
//  XXKFWebImageManager.swift
//  XXPhotoBrowserKingfisher
//
//  Kingfisher 图片适配层（可选 product：XXPhotoBrowserKingfisher）
//

import Foundation
import UIKit
import Kingfisher
import XXPhotoBrowser

/// 基于 Kingfisher 8 的图片加载器，支持 GIF / 内存缓存。
///
/// Kingfisher 8 将 `kf.setImage` / `kf.cancelDownloadTask` 等 UI 相关 API
/// 标注为 `@MainActor`，因此本类整体隔离到主线程（与 UIKit 调用语义一致）。
///
/// 通过 `XXPhotoBrowserKingfisher` product 引入后，可用以下任一方式启用：
/// - `configure.useKingfisherImager()`
/// - `configure.setupWebImageProtocol(XXKFWebImageManager())`
@MainActor
@objc open class XXKFWebImageManager: NSObject, @preconcurrency XXWebImageProtocol {
    public var browser: XXPhotoBrowser?
    public var photo: XXPhoto?

    public func imageViewClass() -> UIImageView.Type { AnimatedImageView.self }

    public func setImageFor(_ imageView: UIImageView?,
                            url: URL?,
                            placeholderImage: UIImage?,
                            progress progressBlock: XXWebImageProgressBlock?,
                            completion completionBlock: XXWebImageCompletionBlock?) {
        imageView?.kf.setImage(with: url, placeholder: placeholderImage,
                               progressBlock: { received, total in
            progressBlock?(Int(received), Int(total))
        }, completionHandler: { result in
            switch result {
            case .success(let imageResult):
                completionBlock?(imageResult.image, imageResult.source.url, true, nil)
            case .failure(let err):
                completionBlock?(nil, nil, false, err)
            }
        })
    }

    public func cancelImageRequest(with imageView: UIImageView?) {
        imageView?.kf.cancelDownloadTask()
    }

    public func imageFromMemory(for url: URL?) -> UIImage? {
        ImageCache.default.retrieveImageInMemoryCache(forKey: url?.absoluteString ?? "")
    }

    public func image(with data: Data?) -> UIImage? {
        guard let data else { return nil }
        let options = ImageCreatingOptions(scale: 1, duration: 0.0, preloadAll: true, onlyFirstFrame: false)
        return KingfisherWrapper.image(data: data, options: options)
    }

    public func clearMemory(for url: URL?) {
        ImageCache.default.removeImage(forKey: url?.absoluteString ?? "")
    }

    public func clearMemory() {
        ImageCache.default.clearMemoryCache()
    }
}

// MARK: - 便捷安装

public extension XXPhotoBrowserConfigure {
    /// 将图片加载器切换为 Kingfisher 8 实现（需在主线程调用）。
    @MainActor
    @discardableResult
    func useKingfisherImager() -> XXKFWebImageManager {
        let manager = XXKFWebImageManager()
        setupWebImageProtocol(manager)
        return manager
    }
}
