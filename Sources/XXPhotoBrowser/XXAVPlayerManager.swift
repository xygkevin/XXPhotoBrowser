//
//  XXAVPlayerManager.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 系统 AVPlayer 视频播放管理
//

import Foundation
import UIKit
import AVFoundation

/// AVPlayer 承载视图
internal final class XXAVPlayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
}

open class XXAVPlayerManager: NSObject, XXVideoPlayerProtocol {

    public weak var browser: XXPhotoBrowser?
    public var videoPlayView: UIView?
    public weak var coverImage: UIImage?
    public var assetURL: URL?

    public private(set) var isPlaying = false
    public private(set) var currentTime: TimeInterval = 0 {
        didSet { playerPlayTimeChange?(self, currentTime, totalTime) }
    }
    public private(set) var totalTime: TimeInterval = 0
    public private(set) var status: XXVideoPlayerStatus = .prepared {
        didSet { playerStatusChange?(self, status) }
    }
    public var playerStatusChange: ((XXVideoPlayerProtocol, XXVideoPlayerStatus) -> Void)?
    public var playerPlayTimeChange: ((XXVideoPlayerProtocol, TimeInterval, TimeInterval) -> Void)?
    public var playerGetVideoSize: ((XXVideoPlayerProtocol, CGSize) -> Void)?
    public var error: Error?
    public weak var photo: XXPhoto?

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var seekTime: TimeInterval = 0
    private var completionHandler: ((Bool) -> Void)?

    private var isPlay = false
    private var observations: [NSKeyValueObservation] = []
    private var notificationObservers: [NSObjectProtocol] = []

    private lazy var playerView: XXAVPlayerView = XXAVPlayerView()

    public override init() {
        super.init()
        videoPlayView = playerView
    }

    deinit {
        xx_stop()
    }

    // MARK: - XXVideoPlayerProtocol

    public func xx_prepareToPlay() {
        guard assetURL != nil else { return }
        status = .prepared
        initPlayer()
    }

    public func xx_play() {
        player?.play()
        isPlaying = true
        if status != .prepared { status = .playing }
    }

    public func xx_replay() {
        xx_seekToTime(0) { [weak self] _ in
            guard let self else { return }
            self.xx_play()
            self.currentTime = 0
            self.status = .playing
        }
    }

    public func xx_pause() {
        guard isPlaying else { return }
        player?.pause()
        player?.currentItem?.cancelPendingSeeks()
        isPlaying = false
        status = .paused
    }

    public func xx_stop() {
        guard player != nil else { return }
        xx_pause()
        removePlayerObserver()
        currentTime = 0
        player = nil
        videoPlayView?.removeFromSuperview()
        seekTime = 0
        completionHandler = nil
        totalTime = 0
        isPlaying = false
    }

    public func xx_seekToTime(_ time: TimeInterval, completionHandler: ((Bool) -> Void)?) {
        if totalTime > 0 {
            player?.currentItem?.cancelPendingSeeks()
            let timeScale = player?.currentItem?.asset.duration.timescale ?? 600
            let seek = CMTimeMakeWithSeconds(time, preferredTimescale: timeScale)
            player?.seek(to: seek, completionHandler: completionHandler ?? { _ in })
        } else {
            seekTime = time
            self.completionHandler = completionHandler
        }
    }

    public func xx_updateFrame(_ frame: CGRect) {
        videoPlayView?.frame = frame
    }

    public func xx_setMute(_ mute: Bool) {
        player?.isMuted = mute
    }

    // MARK: - Player 初始化

    private func initPlayer() {
        if player != nil { xx_stop() }
        guard let assetURL else { return }
        let item = AVPlayerItem(url: assetURL)
        let newPlayer = AVPlayer(playerItem: item)
        player = newPlayer
        if browser?.configure.isVideoMutedPlay == true { xx_setMute(true) }

        if let layer = videoPlayView?.layer as? AVPlayerLayer {
            layer.player = newPlayer
            layer.videoGravity = .resizeAspect
        }
        addPlayerObserver()
    }

    // MARK: - 通知

    @objc private func appDidEnterBackground() {
        guard player != nil else { return }
        isPlay = isPlaying
        xx_pause()
    }

    @objc private func appDidEnterPlayground() {
        guard player != nil else { return }
        if isPlay { xx_play() }
    }

    @objc private func playToEnd() {
        guard status != .ended else { return }
        status = .ended
        isPlaying = false
        xx_seekToTime(0, completionHandler: nil)
    }

    // MARK: - Observer

    private func addPlayerObserver() {
        guard let item = player?.currentItem else { return }
        observations.append(item.observe(\.status, options: [.new]) { [weak self] item, _ in
            guard let self else { return }
            switch item.status {
            case .readyToPlay:
                self.status = .playing
                self.totalTime = CMTimeGetSeconds(item.duration)
                if self.timeObserver == nil {
                    self.timeObserver = self.player?.addPeriodicTimeObserver(
                        forInterval: CMTimeMake(value: 1, timescale: 10), queue: .main) { [weak self] time in
                        guard let self, self.player != nil else { return }
                        self.currentTime = CMTimeGetSeconds(time)
                    }
                }
                if self.seekTime != 0 {
                    self.xx_seekToTime(self.seekTime, completionHandler: self.completionHandler)
                    self.seekTime = 0
                }
            case .failed:
                self.error = item.error
                self.status = .failed
            default:
                break
            }
        })
        observations.append(item.observe(\.isPlaybackBufferEmpty, options: [.new]) { [weak self] item, _ in
            guard let self else { return }
            if self.status == .paused || self.status == .ended { return }
            if item.isPlaybackBufferEmpty { self.status = .buffering }
        })
        observations.append(item.observe(\.isPlaybackLikelyToKeepUp, options: [.new]) { [weak self] item, _ in
            guard let self else { return }
            if self.status == .paused || self.status == .ended { return }
            if item.isPlaybackLikelyToKeepUp {
                self.status = .playing
                if self.isPlaying { self.player?.play() }
            }
        })
        observations.append(item.observe(\.presentationSize, options: [.new]) { [weak self] item, _ in
            guard let self else { return }
            self.playerGetVideoSize?(self, item.presentationSize)
        })

        let center = NotificationCenter.default
        notificationObservers.append(center.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            self?.playToEnd()
        })
        notificationObservers.append(center.addObserver(
            forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.appDidEnterBackground()
        })
        notificationObservers.append(center.addObserver(
            forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.appDidEnterPlayground()
        })
    }

    private func removePlayerObserver() {
        if let timeObserver { player?.removeTimeObserver(timeObserver) }
        timeObserver = nil
        observations.forEach { $0.invalidate() }
        observations.removeAll()
        notificationObservers.forEach { NotificationCenter.default.removeObserver($0) }
        notificationObservers.removeAll()
    }
}
