//
//  XXAlamofireLivePhotoManager.swift
//  XXPhotoBrowserAlamofire
//
//  Alamofire LivePhoto 适配层（可选 product：XXPhotoBrowserAlamofire）
//  使用核心包内置的 XXLivePhotoManager 与 XXLivePhotoProtocol
//

import Foundation
import UIKit
import PhotosUI
import Alamofire
import XXPhotoBrowser

@objc open class XXAlamofireLivePhotoManager: NSObject, XXLivePhotoProtocol {

    public weak var browser: XXPhotoBrowser?
    public weak var photo: XXPhoto?
    public var isPlaying = false
    public var liveStatusChanged: ((XXLivePhotoProtocol, XXLivePlayStatus) -> Void)?

    public lazy var livePhotoView: PHLivePhotoView? = {
        let view = PHLivePhotoView()
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.delegate = self
        if browser?.configure.isLivePhotoMutedPlay == true { view.isMuted = true }
        return view
    }()

    private var progressBlock: ((Float) -> Void)?
    private var completionBlock: ((Bool) -> Void)?
    private var filePathList: [String] = []
    private let progressRatio: Float = 4 / 5.0

    private lazy var fileDirectory: String = {
        let path = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        let dir = path + "/livePhoto"
        if !FileManager.default.fileExists(atPath: dir) {
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        }
        return dir
    }()

    deinit {
        if browser?.configure.isClearMemoryForLivePhoto == true { xx_clear() }
        XXLivePhotoManager.deallocManager()
    }

    public func loadLivePhoto(with photo: XXPhoto, targetSize: CGSize,
                              progressBlock: ((Float) -> Void)?, completion: ((Bool) -> Void)?) {
        self.photo = photo
        self.progressBlock = progressBlock
        self.completionBlock = completion

        if let asset = photo.imageAsset, asset.mediaSubtypes.contains(.photoLive) {
            loadFromAsset(asset, targetSize: targetSize)
        } else if let videoURL = photo.videoUrl {
            let fm = FileManager.default
            if fm.fileExists(atPath: videoURL.path) {
                load(videoPath: videoURL.path, imagePath: photo.url?.path, targetSize: targetSize)
                return
            }
            let videoPath = filePath(with: videoURL, ext: "mov")
            let imagePath: String? = photo.url.map { filePath(with: $0, ext: "jpg") }
            if fm.fileExists(atPath: videoPath) {
                load(videoPath: videoPath, imagePath: imagePath, targetSize: targetSize)
                return
            }
            try? fm.removeItem(atPath: videoPath)
            if let imagePath { try? fm.removeItem(atPath: imagePath) }

            let videoDest: DownloadRequest.Destination = { _, _ in (URL(fileURLWithPath: videoPath), []) }
            if let imageURL = photo.url, let imagePath {
                let imageDest: DownloadRequest.Destination = { _, _ in (URL(fileURLWithPath: imagePath), []) }
                var videoProgress: Float = 0, imageProgress: Float = 0
                var videoDone = false, imageDone = false

                AF.download(videoURL, to: videoDest)
                    .downloadProgress { [weak self] p in
                        guard let self else { return }
                        videoProgress = p.totalUnitCount > 0
                            ? Float(p.completedUnitCount / p.totalUnitCount) : 0
                        self.progressBlock?((videoProgress + imageProgress) / 2 * self.progressRatio)
                    }
                    .response { [weak self] response in
                        guard let self else { return }
                        if response.error != nil { self.completionBlock?(false); return }
                        videoDone = true
                        if let fileURL = response.fileURL { self.filePathList.append(fileURL.path) }
                        if videoDone && imageDone {
                            self.load(videoPath: videoPath, imagePath: imagePath, targetSize: targetSize)
                        }
                    }
                    .resume()

                AF.download(imageURL, to: imageDest)
                    .downloadProgress { [weak self] p in
                        guard let self else { return }
                        imageProgress = p.totalUnitCount > 0
                            ? Float(p.completedUnitCount / p.totalUnitCount) : 0
                        self.progressBlock?((videoProgress + imageProgress) / 2 * self.progressRatio)
                    }
                    .response { [weak self] response in
                        guard let self else { return }
                        if response.error != nil { self.completionBlock?(false); return }
                        imageDone = true
                        if let fileURL = response.fileURL { self.filePathList.append(fileURL.path) }
                        if videoDone && imageDone {
                            self.load(videoPath: videoPath, imagePath: imagePath, targetSize: targetSize)
                        }
                    }
                    .resume()
            } else {
                AF.download(videoURL, to: videoDest)
                    .downloadProgress { [weak self] p in
                        guard let self else { return }
                        let value = p.totalUnitCount > 0
                            ? Float(p.completedUnitCount / p.totalUnitCount) : 0
                        self.progressBlock?(value * self.progressRatio)
                    }
                    .response { [weak self] response in
                        guard let self else { return }
                        if response.error != nil { self.completionBlock?(false); return }
                        if let fileURL = response.fileURL { self.filePathList.append(fileURL.path) }
                        self.load(videoPath: videoPath, imagePath: imagePath, targetSize: targetSize)
                    }
                    .resume()
            }
        }
    }

    public func xx_play() {
        if isPlaying { return }
        livePhotoView?.startPlayback(with: .full)
    }

    public func xx_stop() {
        if !isPlaying { return }
        livePhotoView?.stopPlayback()
    }

    public func xx_clear() {
        let fm = FileManager.default
        filePathList.forEach { try? fm.removeItem(atPath: $0) }
        guard let photo else { return }
        if let url = photo.videoUrl { try? fm.removeItem(atPath: filePath(with: url, ext: "mov")) }
        if let url = photo.url { try? fm.removeItem(atPath: filePath(with: url, ext: "jpg")) }
    }

    public func xx_updateFrame(_ frame: CGRect) { livePhotoView?.frame = frame }
    public func xx_setMute(_ mute: Bool) { livePhotoView?.isMuted = mute }

    // MARK: - Private

    private func loadFromAsset(_ asset: PHAsset, targetSize: CGSize) {
        XXLivePhotoManager.default.createLivePhoto(with: asset, targetSize: targetSize,
                                                   progressBlock: { [weak self] p in
            self?.progressBlock?(p / 5.0 + (self?.progressRatio ?? 0))
        }) { [weak self] livePhoto, _ in
            guard let self else { return }
            if let livePhoto {
                self.livePhotoView?.livePhoto = livePhoto
                self.progressBlock?(1)
                self.completionBlock?(true)
            } else {
                self.completionBlock?(false)
            }
        }
    }

    private func load(videoPath: String, imagePath: String?, targetSize: CGSize) {
        guard FileManager.default.fileExists(atPath: videoPath) else {
            completionBlock?(false); return
        }
        var validImagePath = imagePath
        if let p = imagePath, !FileManager.default.fileExists(atPath: p) { validImagePath = nil }
        XXLivePhotoManager.default.handleData(withVideoPath: videoPath, imagePath: validImagePath,
                                              progressBlock: { [weak self] p in
            self?.progressBlock?(p / 5.0 + (self?.progressRatio ?? 0))
        }) { [weak self] outVideo, outImage, err in
            guard let self else { return }
            if err != nil { self.completionBlock?(false); return }
            self.createLivePhoto(outVideo, outImage, targetSize)
        }
    }

    private func createLivePhoto(_ videoPath: String?, _ imagePath: String?, _ targetSize: CGSize) {
        guard let videoPath, let imagePath else { completionBlock?(false); return }
        if !isBundlePath(videoPath) { filePathList.append(videoPath) }
        if !isBundlePath(imagePath) { filePathList.append(imagePath) }
        XXLivePhotoManager.default.createLivePhoto(withVideoPath: videoPath, imagePath: imagePath,
                                                   targetSize: targetSize) { [weak self] livePhoto, _ in
            guard let self else { return }
            if let livePhoto {
                self.livePhotoView?.livePhoto = livePhoto
                self.progressBlock?(1)
                self.completionBlock?(true)
            } else {
                self.completionBlock?(false)
            }
        }
    }

    private func filePath(with url: URL, ext: String) -> String {
        fileDirectory + "/" + url.absoluteString.xx_sha256 + "." + ext
    }

    private func isBundlePath(_ path: String) -> Bool { path.hasPrefix(Bundle.main.bundlePath) }
}

extension XXAlamofireLivePhotoManager: PHLivePhotoViewDelegate {
    public func livePhotoView(_ livePhotoView: PHLivePhotoView,
                              canBeginPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) -> Bool {
        browser?.configure.isLivePhotoLongPressPlay ?? false
    }
    public func livePhotoView(_ livePhotoView: PHLivePhotoView,
                              willBeginPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) {
        autoresize(livePhotoView)
        isPlaying = true
        liveStatusChanged?(self, .begin)
    }
    public func livePhotoView(_ livePhotoView: PHLivePhotoView,
                              didEndPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) {
        isPlaying = false
        liveStatusChanged?(self, .ended)
    }
    private func autoresize(_ view: UIView) {
        for sub in view.subviews {
            sub.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            autoresize(sub)
        }
    }
}

// MARK: - 便捷安装

public extension XXPhotoBrowserConfigure {
    /// 将 LivePhoto 加载器切换为 Alamofire 实现。
    @discardableResult
    func useAlamofireLivePhoto() -> XXAlamofireLivePhotoManager {
        let manager = XXAlamofireLivePhotoManager()
        setupLivePhotoProtocol(manager)
        return manager
    }
}
