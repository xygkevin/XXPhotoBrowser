//
//  XXPhotoView+Image.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 图片加载与布局
//

import Foundation
import UIKit

extension XXPhotoView {

    /// 加载图片
    func loadImage(with photo: XXPhoto?, isOrigin: Bool) {
        cancelImageLoad()
        guard let photo else {
            imageView.image = nil
            adjustFrame()
            return
        }
        resetImageView()

        if !photo.isVideo && configure.isShowPlayImage {
            playBtn.isHidden = true
        } else if photo.isVideo && !photo.autoPlay && !photo.isVideoClicked {
            addSubview(playBtn)
            playBtn.isHidden = false
        }

        scrollView.setZoomScale(1.0, animated: false)
        imager?.photo = photo

        // 优先加载缓存图片
        var placeholderImage: UIImage?
        if let image = imager?.imageFromMemory(for: photo.url) {
            photo.finished = true
            placeholderImage = image
        }
        if let originImage = imager?.imageFromMemory(for: photo.originUrl) {
            photo.originFinished = true
            placeholderImage = originImage
        }
        if placeholderImage == nil { placeholderImage = photo.sourceImageView?.image }
        if placeholderImage == nil { placeholderImage = photo.placeholderImage }

        imageView.image = placeholderImage
        imageView.contentMode = photo.sourceImageView?.contentMode ?? .scaleAspectFit
        scrollView.isScrollEnabled = false

        if let image = photo.image {
            setupImageView(image)
        } else if photo.imageAsset != nil {
            loadAssetImage(with: photo, isOrigin: isOrigin, placeholderImage: placeholderImage)
        } else {
            loadWebImage(with: photo, isOrigin: isOrigin, placeholderImage: placeholderImage)
        }
    }

    /// 加载原图（必须传 originUrl）
    func loadOriginImage() {
        photo?.image = nil
        photo?.finished = false
        photo?.failed = false
        loadImage(with: photo, isOrigin: true)
    }

    func cancelImageLoad() {
        imager?.cancelImageRequest(with: imageView)
    }

    // MARK: - 相册资源

    private func loadAssetImage(with photo: XXPhoto, isOrigin: Bool, placeholderImage: UIImage?) {
        addSubview(loadingView)
        if !photo.failed { loadingView.hideFailure() }
        adjustFrame()

        if !photo.failed && placeholderImage == nil {
            if isOrigin && configure.originLoadStyle != .custom { loadingView.startLoading() }
            else if !isOrigin && configure.loadStyle != .custom { loadingView.startLoading() }
        }

        photo.getImage { [weak self] data, image, error in
            guard let self else { return }
            var newImage: UIImage?
            if let data {
                newImage = self.imager?.image(with: data)
                if newImage == nil { newImage = UIImage.xxbrowser_image(with: data) }
            } else {
                newImage = image
            }
            if let newImage {
                self.setupImageView(newImage)
            } else {
                self.loadFailed(error: error ?? XXPhotoBrowserError.imageLoadFailed.nsError)
                if self.configure.failStyle != .custom {
                    self.addSubview(self.loadingView)
                    self.loadingView.showFailure()
                }
            }
        }
    }

    // MARK: - 网络图片

    private func loadWebImage(with photo: XXPhoto, isOrigin: Bool, placeholderImage: UIImage?) {
        addSubview(loadingView)
        if !photo.failed { loadingView.hideFailure() }

        if imageView.image != nil || photo.sourceFrame != .zero { adjustFrame() }

        let url: URL?
        if photo.originUrl != nil && photo.originFinished {
            url = photo.originUrl
        } else {
            url = (isOrigin && photo.originUrl != nil) ? photo.originUrl : photo.url
        }

        if let url, !url.absoluteString.isEmpty {
            if !photo.failed && placeholderImage == nil {
                if isOrigin && configure.originLoadStyle != .custom { loadingView.startLoading() }
                else if !isOrigin && configure.loadStyle != .custom { loadingView.startLoading() }
            }

            guard let imager else {
                // 无图片加载器时，尝试本地 bundle 图片
                var image = XXPhotoBrowserImage(url.path)
                if image == nil { image = imageView.image }
                if let image {
                    imageView.image = image
                    imageSize = image.size
                    photo.finished = true
                    if isOrigin { photo.originFinished = true }
                    loadProgress(1.0, isOriginImage: isOrigin)
                    scrollView.isScrollEnabled = true
                    loadingView.stopLoading()
                    adjustFrame()
                } else {
                    photo.failed = true
                    loadingView.stopLoading()
                    handleImageFailure(XXPhotoBrowserError.imageLoadFailed.nsError)
                }
                return
            }

            let progressBlock: XXWebImageProgressBlock = { [weak self] received, expected in
                guard expected > 0 else { return }
                var p = Float(received) / Float(expected)
                if p < 0 { p = 0 }
                DispatchQueue.main.async { [weak self] in
                    self?.loadProgress(p, isOriginImage: isOrigin)
                }
            }
            let completionBlock: XXWebImageCompletionBlock = { [weak self] image, _, finished, error in
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    if let error {
                        photo.failed = true
                        self.loadingView.stopLoading()
                        self.loadFailed(error: error)
                        if self.configure.failStyle != .custom {
                            self.addSubview(self.loadingView)
                            self.loadingView.showFailure()
                        }
                    } else {
                        if let image { self.imageSize = image.size }
                        photo.finished = true
                        if isOrigin { photo.originFinished = true }
                        self.loadProgress(1.0, isOriginImage: isOrigin)
                        self.scrollView.isScrollEnabled = true
                        self.loadingView.stopLoading()
                    }
                    if !isOrigin { self.adjustFrame() }
                    if self.imageView.image != nil && self.imageView.frame.size == .zero { self.adjustFrame() }
                    if self.imageView.image == nil && self.imageSize != .zero { self.adjustFrame() }
                }
            }

            imager.setImageFor(imageView, url: url, placeholderImage: placeholderImage,
                               progress: progressBlock, completion: completionBlock)
        } else {
            if imageView.image != nil {
                photo.finished = true
                scrollView.isScrollEnabled = true
                loadingView.stopLoading()
            } else {
                photo.failed = true
                loadingView.stopLoading()
                handleImageFailure(XXPhotoBrowserError.imageLoadFailed.nsError)
            }
            adjustFrame()
        }
    }

    private func handleImageFailure(_ error: Error) {
        loadFailed(error: error)
        if configure.failStyle != .custom {
            addSubview(loadingView)
            loadingView.showFailure()
        }
    }

    // MARK: - 布局

    func adjustImageFrame() {
        let frame = scrollView.frame
        if frame.width == 0 || frame.height == 0 { return }

        if imageView.image != nil || imageSize != .zero {
            var size = imageView.image?.size ?? .zero
            if size == .zero { size = imageSize }
            // 视频处理，保证视频可以完全显示
            if photo?.isVideo == true && photo?.videoSize != .zero {
                size = photo?.videoSize ?? size
                imageView.contentMode = .scaleAspectFit
            }
            if size.width == 0 { size.width = scrollView.frame.width }
            if size.height == 0 { size.height = scrollView.frame.height }

            var imageFrame = CGRect(origin: .zero, size: size)
            let ratio = frame.width / imageFrame.width
            imageFrame.size.width = frame.width
            imageFrame.size.height = ratio * imageFrame.height

            if !configure.isFullWidthForLandScape || photo?.isVideo == true {
                if imageFrame.height > frame.height {
                    let scale = imageFrame.width / imageFrame.height
                    imageFrame.size.height = frame.height
                    imageFrame.size.width = imageFrame.height * scale
                }
            }

            imageView.bounds = imageFrame
            scrollView.contentSize = imageView.frame.size

            if imageFrame.height <= scrollView.bounds.height {
                imageView.center = CGPoint(x: scrollView.bounds.width * 0.5,
                                           y: scrollView.bounds.height * 0.5)
            } else {
                imageView.center = CGPoint(x: scrollView.bounds.width * 0.5,
                                           y: imageFrame.height * 0.5)
            }

            doubleZoomScale = configure.doubleZoomScale
            if photo?.isVideo == true && configure.isVideoZoomDisabled {
                doubleZoomScale = 1
                realZoomScale = 1
            } else {
                let scaleH = frame.height / imageFrame.height
                let scaleW = frame.width / imageFrame.width
                realZoomScale = max(max(scaleH, scaleW), configure.maxZoomScale)
                if doubleZoomScale == configure.maxZoomScale {
                    doubleZoomScale = realZoomScale
                } else if doubleZoomScale > realZoomScale {
                    doubleZoomScale = realZoomScale
                }
            }
            scrollView.minimumZoomScale = 1.0
            scrollView.maximumZoomScale = realZoomScale
        } else if let sourceFrame = photo?.sourceFrame, sourceFrame != .zero {
            if sourceFrame.width == 0 || sourceFrame.height == 0 { return }
            let width = frame.width
            let height = width * sourceFrame.height / sourceFrame.width
            imageView.bounds = CGRect(x: 0, y: 0, width: width, height: height)
            imageView.center = CGPoint(x: frame.width * 0.5, y: frame.height * 0.5)
            scrollView.contentSize = imageView.frame.size
        } else {
            imageView.bounds = CGRect(x: 0, y: 0, width: frame.width, height: frame.height)
            imageView.center = CGPoint(x: frame.width * 0.5, y: frame.height * 0.5)
            scrollView.contentSize = imageView.frame.size
        }

        if photo?.isZooming == true {
            scrollView.setZoomScale(1.0, animated: false)
            setScrollMaxZoomScale(photo?.zoomScale ?? 1)
            zoom(to: photo?.zoomRect ?? .zero, animated: false)
            scrollView.contentOffset = photo?.zoomOffset ?? .zero
            setScrollMaxZoomScale(realZoomScale)
        } else {
            if scrollView.contentSize.height < scrollView.frame.height {
                scrollView.contentOffset = .zero
            } else {
                scrollView.contentOffset = photo?.offset ?? .zero
            }
        }

        loadingView.frame = bounds
        videoLoadingView.frame = bounds
        liveLoadingView.frame = bounds
        updateFrame()
    }

    func setupImageView(_ image: UIImage) {
        photo?.finished = true
        imageView.image = image
        scrollView.isScrollEnabled = true
        loadingView.stopLoading()
        loadingView.hideFailure()
        loadingView.removeFromSuperview()
        adjustFrame()
    }

    func loadProgress(_ progress: Float, isOriginImage: Bool) {
        if configure.loadStyle == .custom || configure.originLoadStyle == .custom {
            delegate?.photoView(self, loadProgress: progress, isOriginImage: isOriginImage)
        }
        if configure.loadStyle == .determinate || configure.originLoadStyle == .determinate ||
            configure.loadStyle == .determinateSector || configure.originLoadStyle == .determinateSector {
            loadingView.progress = CGFloat(progress)
        }
    }
}
