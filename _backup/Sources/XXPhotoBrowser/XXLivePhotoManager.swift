//
//  XXLivePhotoManager.swift
//  XXPhotoBrowser
//
//  Swift 重写版（内置，替代 OC 版 XXLivePhotoManager 依赖）
//  负责：视频处理、LivePhoto 合成、保存到相册
//

import Foundation
import UIKit
import Photos
import AVFoundation
import CoreMedia
import ImageIO
import UniformTypeIdentifiers

public final class XXLivePhotoManager {

    public static let `default` = XXLivePhotoManager()

    private let fileManager = FileManager.default
    private let livePhotoPath: String = {
        let doc = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        return (doc as NSString).appendingPathComponent("XXLivePhoto")
    }()

    var outVideoPath: String { (livePhotoPath as NSString).appendingPathComponent("livephoto.mov") }
    var outImageHeicPath: String { (livePhotoPath as NSString).appendingPathComponent("livephoto.heic") }
    var outImageJpegPath: String { (livePhotoPath as NSString).appendingPathComponent("livephoto.jpeg") }

    private init() {
        if !fileManager.fileExists(atPath: livePhotoPath) {
            try? fileManager.createDirectory(atPath: livePhotoPath,
                                             withIntermediateDirectories: true)
        }
    }

    public static func deallocManager() {
        let manager = XXLivePhotoManager.default
        manager.removeFile(at: manager.outVideoPath)
        manager.removeFile(at: manager.outImageHeicPath)
        manager.removeFile(at: manager.outImageJpegPath)
    }

    // MARK: - 处理数据（视频 → 配对文件）

    public func handleData(withVideoPath videoPath: String,
                    imagePath: String? = nil,
                    progressBlock: ((Float) -> Void)? = nil,
                    completion: ((String?, String?, Error?) -> Void)? = nil) {
        guard isLocalPath(videoPath) else {
            completion?(nil, nil, error("video is not local path")); return
        }
        if let imagePath, !imagePath.isEmpty, !isLocalPath(imagePath) {
            completion?(nil, nil, error("image is not local path")); return
        }

        let asset = AVAsset(url: URL(fileURLWithPath: videoPath))
        let videoIdentifier = videoIdentifier(of: asset)
        let imageIdentifier = imagePath.flatMap { imageIdentifier(at: $0) }

        if let v = videoIdentifier, let i = imageIdentifier, v == i {
            progressBlock?(1)
            completion?(videoPath, imagePath, nil)
            return
        }

        if let v = videoIdentifier {
            exportImage(asset: asset, imagePath: imagePath, identifier: v) { path, err in
                if let err { completion?(nil, nil, err); return }
                if let path { completion?(videoPath, path, nil) }
            }
            return
        }

        let identifier = UUID().uuidString
        var outVideo: String?
        var outImage: String?

        func tryComplete() {
            if let outVideo, let outImage { completion?(outVideo, outImage, nil) }
        }

        exportVideo(asset: asset, identifier: identifier, progressBlock: progressBlock) { path, err in
            if let err { completion?(nil, nil, err); return }
            outVideo = path
            tryComplete()
        }
        exportImage(asset: asset, imagePath: imagePath, identifier: identifier) { path, err in
            if let err { completion?(nil, nil, err); return }
            outImage = path
            tryComplete()
        }
    }

    // MARK: - 合成 LivePhoto

    public func createLivePhoto(withVideoPath videoPath: String,
                         imagePath: String,
                         targetSize: CGSize,
                         completion: ((PHLivePhoto?, Error?) -> Void)? = nil) {
        guard isLocalPath(videoPath) else {
            completion?(nil, error("video is not local path")); return
        }
        guard isLocalPath(imagePath) else {
            completion?(nil, error("image is not local path")); return
        }
        PHLivePhoto.request(
            withResourceFileURLs: [URL(fileURLWithPath: videoPath), URL(fileURLWithPath: imagePath)],
            placeholderImage: nil, targetSize: targetSize, contentMode: .aspectFill) { livePhoto, _ in
            if let livePhoto { completion?(livePhoto, nil) }
            else { completion?(nil, self.error("create livephoto failed")) }
        }
    }

    public func createLivePhoto(with asset: PHAsset,
                         targetSize: CGSize,
                         progressBlock: ((Float) -> Void)? = nil,
                         completion: ((PHLivePhoto?, Error?) -> Void)? = nil) {
        if asset.mediaType == .video {
            createLivePhotoWithVideoAsset(asset, targetSize: targetSize,
                                          progressBlock: progressBlock, completion: completion)
        } else if asset.mediaType == .image && asset.mediaSubtypes.contains(.photoLive) {
            let options = PHLivePhotoRequestOptions()
            options.isNetworkAccessAllowed = true
            options.progressHandler = { progress, _, _, _ in
                DispatchQueue.main.async { if progress != 0 { progressBlock?(Float(progress)) } }
            }
            PHImageManager.default().requestLivePhoto(
                for: asset, targetSize: targetSize, contentMode: .aspectFill, options: options) { livePhoto, _ in
                DispatchQueue.main.async {
                    if let livePhoto { completion?(livePhoto, nil) }
                    else { completion?(nil, self.error("create livephoto failed")) }
                }
            }
        } else {
            completion?(nil, error("asset is not available"))
        }
    }

    private func createLivePhotoWithVideoAsset(_ asset: PHAsset, targetSize: CGSize,
                                               progressBlock: ((Float) -> Void)?,
                                               completion: ((PHLivePhoto?, Error?) -> Void)?) {
        let options = PHVideoRequestOptions()
        options.deliveryMode = .automatic
        options.isNetworkAccessAllowed = true
        PHImageManager.default().requestAVAsset(forVideo: asset, options: options) { [weak self] avAsset, _, _ in
            guard let self else { return }
            if let urlAsset = avAsset as? AVURLAsset {
                self.handleData(withVideoPath: urlAsset.url.path, progressBlock: progressBlock) { video, image, _ in
                    guard let video, let image else {
                        completion?(nil, self.error("handle video failed")); return
                    }
                    self.createLivePhoto(withVideoPath: video, imagePath: image,
                                         targetSize: targetSize, completion: completion)
                }
            } else {
                completion?(nil, self.error("video asset is not available"))
            }
        }
    }

    // MARK: - 保存到相册

    func saveLivePhoto(withVideoPath videoPath: String, imagePath: String,
                       completion: ((Bool, Error?) -> Void)? = nil) {
        guard isLocalPath(videoPath) else { completion?(false, error("video is not local path")); return }
        guard isLocalPath(imagePath) else { completion?(false, error("image is not local path")); return }
        PHPhotoLibrary.requestAuthorization { [weak self] status in
            guard let self else { return }
            if status == .authorized {
                PHPhotoLibrary.shared().performChanges({
                    let request = PHAssetCreationRequest.forAsset()
                    let options = PHAssetResourceCreationOptions()
                    request.addResource(with: .pairedVideo,
                                        fileURL: URL(fileURLWithPath: videoPath), options: options)
                    request.addResource(with: .photo,
                                        fileURL: URL(fileURLWithPath: imagePath), options: options)
                }) { success, err in
                    DispatchQueue.main.async { completion?(success, err) }
                }
            } else {
                DispatchQueue.main.async { completion?(false, self.error("not authorized")) }
            }
        }
    }

    // MARK: - 视频导出（裁剪 + 写入 metadata）

    private func exportVideo(asset: AVAsset, identifier: String,
                             progressBlock: ((Float) -> Void)?,
                             completion: @escaping (String?, Error?) -> Void) {
        guard let urlAsset = asset as? AVURLAsset else {
            completion(nil, error("video asset is not available")); return
        }
        let length = CMTimeGetSeconds(asset.duration)
        var cutLength: Float64 = 0
        if #available(iOS 16.0, *) {
            if length > 6 { cutLength = 6 }
        } else {
            if length > 3 { cutLength = 3 }
        }

        if cutLength > 0 {
            cutVideo(asset: asset, length: cutLength) { [weak self] tempPath, err in
                guard let self else { return }
                if let err { completion(nil, err); return }
                guard let tempPath else { completion(nil, self.error("cut video failed")); return }
                let tempAsset = AVURLAsset(url: URL(fileURLWithPath: tempPath))
                self.exportVideoWithURLAsset(tempAsset, identifier: identifier,
                                             progressBlock: progressBlock) { path, err in
                    self.removeFile(at: tempPath)
                    completion(path, err)
                }
            }
        } else {
            exportVideoWithURLAsset(urlAsset, identifier: identifier,
                                    progressBlock: progressBlock, completion: completion)
        }
    }

    private func cutVideo(asset: AVAsset, length: Float64,
                          completion: @escaping (String?, Error?) -> Void) {
        let composition = AVMutableComposition()
        guard let compositionTrack = composition.addMutableTrack(withMediaType: .video,
                                                                 preferredTrackID: kCMPersistentTrackID_Invalid),
              let assetTrack = asset.tracks(withMediaType: .video).first else {
            completion(nil, error("video track not available")); return
        }
        compositionTrack.preferredTransform = assetTrack.preferredTransform
        let duration = CMTimeMake(value: Int64(length * Double(asset.duration.timescale)),
                                  timescale: asset.duration.timescale)
        do {
            try compositionTrack.insertTimeRange(CMTimeRangeMake(start: .zero, duration: duration),
                                                  of: assetTrack, at: .zero)
        } catch {
            completion(nil, error); return
        }

        let tempPath = (livePhotoPath as NSString).appendingPathComponent("temp.mp4")
        removeFile(at: tempPath)
        guard let session = AVAssetExportSession(asset: composition,
                                                 presetName: AVAssetExportPresetHighestQuality) else {
            completion(nil, error("export session failed")); return
        }
        session.outputURL = URL(fileURLWithPath: tempPath)
        session.outputFileType = .mp4
        session.shouldOptimizeForNetworkUse = true
        session.exportAsynchronously {
            switch session.status {
            case .completed: completion(tempPath, nil)
            case .failed: completion(nil, session.error)
            default: break
            }
        }
    }

    private func exportVideoWithURLAsset(_ urlAsset: AVURLAsset, identifier: String,
                                         progressBlock: ((Float) -> Void)?,
                                         completion: @escaping (String?, Error?) -> Void) {
        guard let metadataURL = metadataURL() else {
            completion(nil, error("获取内部资源出错")); return
        }
        let metadataAsset = AVAsset(url: metadataURL)
        guard let videoReader = try? AVAssetReader(asset: urlAsset),
              let metadataReader = try? AVAssetReader(asset: metadataAsset) else {
            completion(nil, error("asset reader failed")); return
        }
        removeFile(at: outVideoPath)
        guard let writer = try? AVAssetWriter(url: URL(fileURLWithPath: outVideoPath),
                                              fileType: .mov) else {
            completion(nil, error("asset writer failed")); return
        }

        loadTracks(of: urlAsset, mediaType: .video) { [weak self] result in
            guard let self else { return }
            switch result {
            case .failure(let err): completion(nil, err); return
            case .success(let tracks):
                var videoIOs: [(AVAssetWriterInput, AVAssetReaderTrackOutput)] = []
                for track in tracks {
                    let output = AVAssetReaderTrackOutput(
                        track: track,
                        outputSettings: [kCVPixelBufferPixelFormatTypeKey as String:
                                            NSNumber(value: kCVPixelFormatType_32BGRA)])
                    videoReader.add(output)
                    let input = AVAssetWriterInput(
                        mediaType: .video,
                        outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264,
                                         AVVideoWidthKey: track.naturalSize.width,
                                         AVVideoHeightKey: track.naturalSize.height])
                    input.transform = track.preferredTransform
                    input.expectsMediaDataInRealTime = true
                    writer.add(input)
                    videoIOs.append((input, output))
                }
                self.loadTracks(of: metadataAsset, mediaType: .metadata) { result in
                    switch result {
                    case .failure(let err): completion(nil, err); return
                    case .success(let tracks):
                        var metadataIOs: [(AVAssetWriterInput, AVAssetReaderTrackOutput)] = []
                        for track in tracks {
                            let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
                            metadataReader.add(output)
                            let input = AVAssetWriterInput(mediaType: .metadata, outputSettings: nil)
                            writer.add(input)
                            metadataIOs.append((input, output))
                        }
                        writer.metadata = [self.metadataItem(identifier)]
                        writer.startWriting()
                        videoReader.startReading()
                        metadataReader.startReading()
                        writer.startSession(atSourceTime: .zero)

                        let group = DispatchGroup()
                        let maxCount = videoIOs.count + metadataIOs.count
                        var curCount = 0
                        let lock = NSLock()

                        func pump(_ input: AVAssetWriterInput, _ output: AVAssetReaderTrackOutput) {
                            group.enter()
                            input.requestMediaDataWhenReady(on: DispatchQueue(label: "assetWriterQueue")) {
                                while input.isReadyForMoreMediaData {
                                    if let buffer = output.copyNextSampleBuffer() {
                                        input.append(buffer)
                                    } else {
                                        input.markAsFinished()
                                        lock.lock(); curCount += 1
                                        let value = Float(curCount) / Float(maxCount)
                                        lock.unlock()
                                        progressBlock?(value)
                                        group.leave()
                                        break
                                    }
                                }
                            }
                        }
                        for io in videoIOs { pump(io.0, io.1) }
                        for io in metadataIOs { pump(io.0, io.1) }

                        group.notify(queue: .main) {
                            if videoReader.status == .completed && metadataReader.status == .completed
                                && writer.status == .writing {
                                writer.finishWriting {
                                    if let err = writer.error { completion(nil, err) }
                                    else { completion(self.outVideoPath, nil) }
                                }
                            } else {
                                completion(nil, videoReader.error ?? metadataReader.error
                                           ?? writer.error ?? self.error("video writer unknown error"))
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 图片处理

    private func exportImage(asset: AVAsset, imagePath: String?, identifier: String,
                             completion: @escaping (String?, Error?) -> Void) {
        if let imagePath {
            handleImage(at: imagePath, identifier: identifier, completion: completion)
        } else {
            tempImage(from: asset) { [weak self] tempPath, err in
                guard let self else { return }
                if let err { completion(nil, err); return }
                guard let tempPath else { completion(nil, self.error("get image failed")); return }
                self.handleImage(at: tempPath, identifier: identifier) { path, err in
                    self.removeFile(at: tempPath)
                    completion(path, err)
                }
            }
        }
    }

    private func handleImage(at imagePath: String, identifier: String,
                             completion: (String?, Error?) -> Void) {
        var outPath: String
        var type: CFString
        if #available(iOS 14.0, *) {
            let identifiers = (CGImageDestinationCopyTypeIdentifiers() as? [String]) ?? []
            if identifiers.contains(UTType.heic.identifier) {
                type = UTType.heic.identifier as CFString
                outPath = outImageHeicPath
            } else {
                type = UTType.jpeg.identifier as CFString
                outPath = outImageJpegPath
            }
        } else {
            type = UTType.jpeg.identifier as CFString
            outPath = outImageJpegPath
        }
        removeFile(at: outPath)

        guard let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL,
                                                          type, 1, nil),
              let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: imagePath) as CFURL, nil) else {
            completion(nil, error("handle image failed")); return
        }

        let makerAppleKey = kCGImagePropertyMakerAppleDictionary as String
        let metadata = (CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any])
            .flatMap { NSMutableDictionary(dictionary: $0) } ?? NSMutableDictionary()
        let makerNote = (metadata[makerAppleKey] as? [String: Any])
            .flatMap { NSMutableDictionary(dictionary: $0) } ?? NSMutableDictionary()
        makerNote.setValue(identifier, forKey: "17")
        metadata.setObject(makerNote, forKey: makerAppleKey as NSCopying)
        CGImageDestinationAddImageFromSource(dest, source, 0, metadata as CFDictionary)
        let success = CGImageDestinationFinalize(dest)
        completion(success ? outPath : nil, success ? nil : error("handle image failed"))
    }

    private func tempImage(from asset: AVAsset,
                           completion: @escaping (String?, Error?) -> Void) {
        loadTracks(of: asset, mediaType: .video) { [weak self] result in
            guard let self else { return }
            guard case .success(let tracks) = result, let track = tracks.first else {
                completion(nil, self.error("get asset track failed")); return
            }
            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = track.naturalSize
            let time = CMTimeMake(value: 0, timescale: asset.duration.timescale)
            if #available(iOS 16.0, *) {
                generator.generateCGImageAsynchronously(for: time) { cgImage, _, err in
                    if let err { completion(nil, err) }
                    else if let cgImage { self.saveTempImage(cgImage, completion: completion) }
                    else { completion(nil, self.error("get image failed")) }
                }
            } else {
                do {
                    let cg = try generator.copyCGImage(at: time, actualTime: nil)
                    self.saveTempImage(cg, completion: completion)
                } catch {
                    completion(nil, error)
                }
            }
        }
    }

    private func saveTempImage(_ cgImage: CGImage, completion: (String?, Error?) -> Void) {
        let data = UIImage(cgImage: cgImage).pngData()
        let tempPath = (livePhotoPath as NSString).appendingPathComponent("temp.jpg")
        removeFile(at: tempPath)
        if let data, (try? data.write(to: URL(fileURLWithPath: tempPath))) != nil {
            completion(tempPath, nil)
        } else {
            completion(nil, error("get image failed"))
        }
    }

    // MARK: - 工具

    private func loadTracks(of asset: AVAsset, mediaType: AVMediaType,
                            completion: @escaping (Result<[AVAssetTrack], Error>) -> Void) {
        if #available(iOS 15.0, *) {
            asset.loadTracks(withMediaType: mediaType) { tracks, err in
                if let err { completion(.failure(err)) }
                else { completion(.success(tracks ?? [])) }
            }
        } else {
            completion(.success(asset.tracks(withMediaType: mediaType)))
        }
    }

    private func videoIdentifier(of asset: AVAsset) -> String? {
        for item in asset.metadata where item.key as? String == "com.apple.quicktime.content.identifier" {
            return item.value as? String
        }
        return nil
    }

    private func imageIdentifier(at path: String) -> String? {
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
        guard let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let maker = props[kCGImagePropertyMakerAppleDictionary] as? [String: Any] else { return nil }
        return maker["17"] as? String
    }

    private func metadataURL() -> URL? {
        Bundle.module.url(forResource: "metadata", withExtension: "mov")
    }

    private func metadataItem(_ identifier: String) -> AVMetadataItem {
        let item = AVMutableMetadataItem()
        item.key = "com.apple.quicktime.content.identifier" as NSString
        item.keySpace = AVMetadataKeySpace(rawValue: "mdta")
        item.value = identifier as NSString
        item.dataType = "com.apple.metadata.datatype.UTF-8"
        return item
    }

    private func isLocalPath(_ path: String?) -> Bool {
        guard let path, path.hasPrefix("/") else { return false }
        return fileManager.fileExists(atPath: path)
    }

    private func removeFile(at path: String) {
        if fileManager.fileExists(atPath: path) { try? fileManager.removeItem(atPath: path) }
    }

    private func error(_ msg: String) -> NSError {
        NSError(domain: "com.quintgao.livephoto", code: -1,
                userInfo: [NSLocalizedDescriptionKey: msg])
    }
}
