//
//  XXSystemLivePhotoManager.swift
//  XXPhotoBrowser
//
//  系统内置 LivePhoto 管理器（URLSession 下载 + 内置合成，零外部依赖）
//  作为 Alamofire 不可用时的 fallback
//

import Foundation
import UIKit
import PhotosUI
import CommonCrypto

internal final class XXSystemLivePhotoManager: NSObject, XXLivePhotoProtocol {

    weak var browser: XXPhotoBrowser?
    weak var photo: XXPhoto?
    var isPlaying = false
    var liveStatusChanged: ((XXLivePhotoProtocol, XXLivePlayStatus) -> Void)?

    lazy var livePhotoView: PHLivePhotoView? = {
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

    func loadLivePhoto(with photo: XXPhoto, targetSize: CGSize,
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

            if let imageURL = photo.url {
                var videoProgress: Float = 0, imageProgress: Float = 0
                var videoDone = false, imageDone = false
                download(videoURL, to: videoPath) { [weak self] progress in
                    guard let self else { return }
                    videoProgress = progress
                    self.progressBlock?((videoProgress + imageProgress) / 2 * self.progressRatio)
                } completion: { [weak self] success in
                    guard let self else { return }
                    if !success { self.completionBlock?(false); return }
                    videoDone = true
                    self.filePathList.append(videoPath)
                    if videoDone && imageDone {
                        self.load(videoPath: videoPath, imagePath: imagePath, targetSize: targetSize)
                    }
                }
                download(imageURL, to: imagePath!) { [weak self] progress in
                    guard let self else { return }
                    imageProgress = progress
                    self.progressBlock?((videoProgress + imageProgress) / 2 * self.progressRatio)
                } completion: { [weak self] success in
                    guard let self else { return }
                    if !success { self.completionBlock?(false); return }
                    imageDone = true
                    self.filePathList.append(imagePath!)
                    if videoDone && imageDone {
                        self.load(videoPath: videoPath, imagePath: imagePath, targetSize: targetSize)
                    }
                }
            } else {
                download(videoURL, to: videoPath) { [weak self] progress in
                    guard let self else { return }
                    self.progressBlock?(progress * self.progressRatio)
                } completion: { [weak self] success in
                    guard let self else { return }
                    if !success { self.completionBlock?(false); return }
                    self.filePathList.append(videoPath)
                    self.load(videoPath: videoPath, imagePath: imagePath, targetSize: targetSize)
                }
            }
        }
    }

    func xx_play() {
        if isPlaying { return }
        livePhotoView?.startPlayback(with: .full)
    }

    func xx_stop() {
        if !isPlaying { return }
        livePhotoView?.stopPlayback()
    }

    func xx_clear() {
        let fm = FileManager.default
        filePathList.forEach { try? fm.removeItem(atPath: $0) }
        guard let photo else { return }
        if let url = photo.videoUrl { try? fm.removeItem(atPath: filePath(with: url, ext: "mov")) }
        if let url = photo.url { try? fm.removeItem(atPath: filePath(with: url, ext: "jpg")) }
    }

    func xx_updateFrame(_ frame: CGRect) { livePhotoView?.frame = frame }
    func xx_setMute(_ mute: Bool) { livePhotoView?.isMuted = mute }

    // MARK: - Private

    private func download(_ url: URL, to path: String,
                          progress: @escaping (Float) -> Void,
                          completion: @escaping (Bool) -> Void) {
        let task = URLSession.shared.dataTask(with: url) { data, _, err in
            DispatchQueue.main.async {
                if err != nil || data == nil { completion(false); return }
                do {
                    try data!.write(to: URL(fileURLWithPath: path))
                    progress(1)
                    completion(true)
                } catch {
                    completion(false)
                }
            }
        }
        task.resume()
    }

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

    private func isBundlePath(_ path: String) -> Bool { path.hasPrefix(Bundle.main.bundlePath) }

    private func filePath(with url: URL, ext: String) -> String {
        fileDirectory + "/" + url.absoluteString.xx_md5 + "." + ext
    }
}

extension XXSystemLivePhotoManager: PHLivePhotoViewDelegate {
    func livePhotoView(_ livePhotoView: PHLivePhotoView,
                       canBeginPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) -> Bool {
        browser?.configure.isLivePhotoLongPressPlay ?? false
    }
    func livePhotoView(_ livePhotoView: PHLivePhotoView,
                       willBeginPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) {
        autoresize(livePhotoView)
        isPlaying = true
        liveStatusChanged?(self, .begin)
    }
    func livePhotoView(_ livePhotoView: PHLivePhotoView,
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

// MARK: - MD5

// 仅用于将 URL 映射为稳定的本地缓存文件名（非安全用途），与原 Objective-C 版本保持一致。
public extension String {
    var xx_md5: String {
        guard let data = data(using: .utf8) else { return "" }
        var digest = [UInt8](repeating: 0, count: Int(CC_MD5_DIGEST_LENGTH))
        withUnsafeMutableBytes(of: &digest) { buf in
            _ = CC_MD5((data as NSData).bytes, CC_LONG(data.count), buf.baseAddress)
        }
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
