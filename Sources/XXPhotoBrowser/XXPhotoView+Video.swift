//
//  XXPhotoView+Video.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 视频播放相关逻辑
//

import Foundation
import UIKit
import AVFoundation

extension XXPhotoView {

    func videoPlay() {
        photo?.isVideoClicked = true
        didScrollAppear()
    }

    func videoPause() {
        guard let player else { return }
        photo?.isVideoClicked = false
        playBtn.isHidden = false
        player.xx_pause()
    }

    func showVideoLoading() {
        guard photo?.autoPlay == true || photo?.isVideoClicked == true else { return }
        guard let player else { return }
        guard player.assetURL == photo?.videoUrl else { return }
        videoLoadingView.frame = bounds
        addSubview(videoLoadingView)
        loadVideo(true, success: false)
    }

    func hideVideoLoading() {
        guard photo?.autoPlay == true || photo?.isVideoClicked == true else { return }
        guard let player else { return }
        guard player.assetURL == photo?.videoUrl else { return }
        loadVideo(false, success: true)
    }

    func showVideoFailure(_ error: Error) {
        guard photo?.autoPlay == true || photo?.isVideoClicked == true else { return }
        guard let player else { return }
        guard player.assetURL == photo?.videoUrl else { return }
        loadFailed(error: error)
        loadVideo(false, success: false)
    }

    func showVideoPlayBtn() {
        guard photo?.autoPlay == true || photo?.isVideoClicked == true else { return }
        guard let player else { return }
        guard player.assetURL == photo?.videoUrl else { return }
        guard configure.isShowPlayImage else { return }
        playBtn.isHidden = false
    }

    // MARK: - 左右滑动

    func videoDidScrollAppear() {
        if photo?.autoPlay != true || photo?.isVideoClicked != true {
            if playBtn.superview == nil {
                addSubview(playBtn)
                playBtn.sizeToFit()
                playBtn.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
            }
            playBtn.isHidden = false
            return
        }
        guard let player else { return }

        if player.assetURL == nil || player.assetURL != photo?.videoUrl {
            player.photo = photo
            photo?.getVideo { [weak self] url, error in
                guard let self else { return }
                guard let player = self.player else { return }
                if let error {
                    self.loadFailed(error: error)
                    self.loadVideo(false, success: false)
                } else if let url {
                    player.coverImage = self.imageView.image
                    player.assetURL = url
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
                        player.xx_prepareToPlay()
                        self.updateFrame()
                        player.xx_play()
                    }
                }
            }
        } else {
            player.xx_play()
        }

        guard configure.isShowPlayImage else { return }
        if playBtn.superview == nil { addSubview(playBtn) }
        playBtn.isHidden = true
    }

    func videoWillScrollDisappear() {
        guard let player else { return }
        guard configure.isVideoPausedWhenScrollBegan else { return }
        if photo?.autoPlay != true && photo?.isVideoClicked != true {
            if player.isPlaying { player.xx_pause() }
            return
        }
        player.xx_pause()
    }

    func videoDidScrollDisappear() {
        guard let player else { return }
        if photo?.autoPlay != true {
            if photo?.isVideoClicked == true { photo?.isVideoClicked = false }
            player.xx_stop()
            player.assetURL = nil
            playBtn.isHidden = false
            return
        }
        player.xx_pause()
        guard configure.isShowPlayImage else { return }
        playBtn.isHidden = false
    }

    // MARK: - 隐藏滑动

    func videoDidDismissAppear() {
        guard let player else { return }
        guard configure.isVideoPausedWhenDragged else { return }
        if isPlayingWhenPan {
            if player.status == .ended { player.xx_replay() }
            else { player.xx_play() }
            if !configure.isShowPlayImage { return }
            playBtn.isHidden = true
        }
    }

    func videoWillDismissDisappear() {
        guard let player else { return }
        guard configure.isVideoPausedWhenDragged else { return }
        if player.status == .ended {
            if !configure.isShowPlayImage { return }
            playBtn.isHidden = true
        } else {
            if player.isPlaying {
                isPlayingWhenPan = true
                player.xx_pause()
            } else {
                isPlayingWhenPan = false
            }
        }
    }

    func videoDidDismissDisappear() {
        guard let player else { return }
        player.xx_stop()
        player.assetURL = nil
    }

    func videoUpdateFrame() {
        if photo?.isVideo == true && configure.isShowPlayImage {
            playBtn.sizeToFit()
            playBtn.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        }
        guard photo?.autoPlay == true || photo?.isVideoClicked == true else { return }
        guard let player else { return }
        guard player.assetURL == photo?.videoUrl else { return }
        if let playView = player.videoPlayView, playView.superview != imageView {
            imageView.addSubview(playView)
            imageView.isUserInteractionEnabled = true
        }
        if let playView = player.videoPlayView { imageView.bringSubviewToFront(playView) }
        player.xx_updateFrame(imageView.bounds)
    }

    func loadVideo(_ isStart: Bool, success: Bool) {
        loadingView.isHidden = true
        if configure.videoLoadStyle == .custom {
            delegate?.photoView(self, loadStart: isStart, success: success)
        } else {
            if isStart {
                videoLoadingView.startLoading()
            } else {
                if success { videoLoadingView.stopLoading() }
                else { videoLoadingView.showFailure() }
            }
        }
    }
}
