//
//  XXSystemWebImageManager.swift
//  XXPhotoBrowser
//
//  系统内置图片加载器（基于 URLSession + 内存缓存，零外部依赖）
//  作为 Kingfisher 不可用时的 fallback
//

import Foundation
import UIKit

internal final class XXSystemWebImageManager: NSObject, XXWebImageProtocol {

    weak var browser: XXPhotoBrowser?
    weak var photo: XXPhoto?

    private let cache = NSCache<NSString, UIImage>()
    private var tasks: [ UIImageView: URLSessionDataTask] = [:]
    private let lock = NSLock()

    func imageViewClass() -> UIImageView.Type { UIImageView.self }

    func setImageFor(_ imageView: UIImageView?, url: URL?,
                     placeholderImage: UIImage?,
                     progress progressBlock: XXWebImageProgressBlock?,
                     completion completionBlock: XXWebImageCompletionBlock?) {
        guard let imageView else { return }
        cancelImageRequest(with: imageView)
        imageView.image = placeholderImage
        guard let url else {
            completionBlock?(nil, nil, false, XXPhotoBrowserError.imageLoadFailed.nsError)
            return
        }
        let key = url.absoluteString as NSString
        if let cached = cache.object(forKey: key) {
            imageView.image = cached
            completionBlock?(cached, url, true, nil)
            return
        }
        let task = URLSession.shared.dataTask(with: url) { [weak self] data, response, err in
            DispatchQueue.main.async {
                guard let self else { return }
                self.lock.lock(); self.tasks[imageView] = nil; self.lock.unlock()
                if let err {
                    completionBlock?(nil, nil, false, err)
                    return
                }
                guard let data, let image = UIImage(data: data) else {
                    completionBlock?(nil, nil, false, XXPhotoBrowserError.imageLoadFailed.nsError)
                    return
                }
                self.cache.setObject(image, forKey: key)
                imageView.image = image
                completionBlock?(image, url, true, nil)
            }
        }
        lock.lock(); tasks[imageView] = task; lock.unlock()
        task.resume()
    }

    func cancelImageRequest(with imageView: UIImageView?) {
        guard let imageView else { return }
        lock.lock()
        let task = tasks.removeValue(forKey: imageView)
        lock.unlock()
        task?.cancel()
    }

    func imageFromMemory(for url: URL?) -> UIImage? {
        guard let url else { return nil }
        return cache.object(forKey: url.absoluteString as NSString)
    }

    func image(with data: Data?) -> UIImage? {
        guard let data else { return nil }
        return UIImage.xxbrowser_image(with: data) ?? UIImage(data: data)
    }

    func clearMemory(for url: URL?) {
        guard let url else { return }
        cache.removeObject(forKey: url.absoluteString as NSString)
    }

    func clearMemory() { cache.removeAllObjects() }
}
