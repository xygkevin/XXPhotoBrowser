//
//  XXPhotoView+LivePhoto.swift
//  XXPhotoBrowser
//
//  Swift 版本 - LivePhoto 相关逻辑
//

import Foundation
import UIKit
import PhotosUI

extension XXPhotoView {

    func showLiveLoading() {
        guard livePhoto != nil else { return }
        loadingView.isHidden = true
        liveLoadingView.frame = bounds
        addSubview(liveLoadingView)
        liveLoadingView.startLoading()
        if configure.isShowLivePhotoMark { addSubview(liveMarkView) }
        else { liveMarkView.removeFromSuperview() }
    }

    func hideLiveLoading() {
        guard livePhoto != nil else { return }
        liveLoadingView.stopLoading()
    }

    func showLiveFailure(_ error: Error) {
        guard livePhoto != nil else { return }
    }

    // MARK: - 左右滑动

    func liveDidScrollAppear() {
        guard let livePhoto else { return }
        if livePhoto.photo == nil || livePhoto.photo !== photo {
            showLoading()
            livePhoto.photo = photo
            guard let photo else { return }
            livePhoto.loadLivePhoto(with: photo, targetSize: configure.liveTargetSize,
                                    progressBlock: { [weak self] progress in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.liveLoadingView.progress = CGFloat(progress)
                    if progress >= 1.0 { self.hideLoading() }
                }
            }, completion: { [weak self] success in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.hideLoading()
                    if success {
                        self.adjustFrame()
                        livePhoto.xx_play()
                    }
                }
            })
        } else {
            livePhoto.xx_play()
        }
    }

    func liveWillScrollDisappear() {
        guard livePhoto != nil else { return }
        guard configure.isLivePhotoPausedWhenScrollBegan else { return }
        livePhoto?.xx_stop()
    }

    func liveDidScrollDisappear() {
        guard livePhoto != nil else { return }
        livePhoto?.xx_stop()
    }

    // MARK: - 隐藏滑动

    func liveDidDismissAppear() {
        guard livePhoto != nil else { return }
        guard configure.isShowLivePhotoMark else { return }
        liveMarkView.isHidden = false
    }

    func liveWillDismissDisappear() {
        guard livePhoto != nil else { return }
        if configure.isLivePhotoPausedWhenDragged { livePhoto?.xx_stop() }
        guard configure.isShowLivePhotoMark else { return }
        liveMarkView.isHidden = true
    }

    func liveDidDismissDisappear() {
        guard livePhoto != nil else { return }
        livePhoto?.xx_stop()
        if configure.isClearMemoryForLivePhoto { livePhoto?.xx_clear() }
    }

    func liveUpdateFrame() {
        guard let livePhoto else { return }
        guard livePhoto.photo === photo else { return }
        if let liveView = livePhoto.livePhotoView, liveView.superview != imageView {
            imageView.addSubview(liveView)
            imageView.isUserInteractionEnabled = true
        }
        if let liveView = livePhoto.livePhotoView { imageView.bringSubviewToFront(liveView) }
        livePhoto.xx_updateFrame(imageView.bounds)

        if liveMarkView.superview != nil {
            let x: CGFloat = 10
            let y = imageView.frame.minY + 10
            liveMarkView.frame = CGRect(x: x, y: y, width: 64, height: 20)
            if imageView.frame.height > (bounds.height - XXSafeTopSpace() - XXSafeBottomSpace()) {
                var center = liveMarkView.center
                center.y = (XXIsiPhoneX() && !(livePhoto.browser?.isLandscape ?? false))
                    ? (XXSafeTopSpace() + 10) : 30
                liveMarkView.center = center
            }
        }
    }
}
