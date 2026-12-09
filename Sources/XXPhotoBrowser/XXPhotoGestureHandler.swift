//
//  XXPhotoGestureHandler.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 手势处理
//

import Foundation
import UIKit

/// 只允许竖直方向拖拽的 pan 手势
public final class XXPanGestureRecognizer: UIPanGestureRecognizer {
    private static let directionPanThreshold: CGFloat = 5
    fileprivate var isDrag = false
    fileprivate var moveX: CGFloat = 0
    fileprivate var moveY: CGFloat = 0

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        if state == .failed { return }
        guard let touch = touches.first else { return }
        let now = touch.location(in: view)
        let prev = touch.previousLocation(in: view)
        // 必须用 CGFloat 累加：Int 会截断每帧 <1pt 的位移，导致方向判定失效
        moveX += prev.x - now.x
        moveY += prev.y - now.y
        if !isDrag {
            if abs(moveX) > Self.directionPanThreshold {
                state = .failed
            } else if abs(moveY) > Self.directionPanThreshold {
                isDrag = true
            }
        }
    }

    public override func reset() {
        super.reset()
        isDrag = false
        moveX = 0
        moveY = 0
    }
}

open class XXPhotoGestureHandler: XXPhotoBrowserHandler, UIGestureRecognizerDelegate {

    public weak var gestureDelegate: XXPhotoGestureDelegate?

    public lazy var singleTapGesture: UITapGestureRecognizer = {
        let g = UITapGestureRecognizer(target: self, action: #selector(handleSingleTap(_:)))
        g.numberOfTapsRequired = 1
        g.delaysTouchesEnded = false
        g.delegate = self
        return g
    }()
    public lazy var doubleTapGesture: UITapGestureRecognizer = {
        let g = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        g.numberOfTapsRequired = 2
        g.delaysTouchesEnded = false
        g.delegate = self
        return g
    }()
    public lazy var longPressGesture: UILongPressGestureRecognizer = {
        UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
    }()
    public lazy var panGesture: XXPanGestureRecognizer = {
        XXPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
    }()

    public var isClickDismiss = false
    public var isPanBegan = false
    private var photoViewCenter: CGPoint = .zero

    // MARK: - 添加/移除手势

    public func addGestureRecognizer() {
        guard let scrollView = browser?.photoScrollView else { return }
        scrollView.addGestureRecognizer(singleTapGesture)
        if configure?.isDoubleTapDisabled != true {
            singleTapGesture.require(toFail: doubleTapGesture)
            scrollView.addGestureRecognizer(doubleTapGesture)
        }
        scrollView.addGestureRecognizer(longPressGesture)
        addPanGesture(true)
    }

    public func addPanGesture(_ isFirst: Bool) {
        guard let configure else { return }
        if isFirst || configure.isScreenRotateDisabled {
            addPanGestureIfNeeded()
        } else if browser?.currentOrientation == .portrait {
            addPanGestureIfNeeded()
        }
    }

    private func addPanGestureIfNeeded() {
        guard let scrollView = browser?.photoScrollView else { return }
        if scrollView.gestureRecognizers?.contains(panGesture) != true {
            scrollView.addGestureRecognizer(panGesture)
        }
    }

    public func removePanGesture() {
        guard let scrollView = browser?.photoScrollView else { return }
        if scrollView.gestureRecognizers?.contains(panGesture) == true {
            scrollView.removeGestureRecognizer(panGesture)
        }
    }

    // MARK: - UIGestureRecognizerDelegate

    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                                  shouldReceive touch: UITouch) -> Bool {
        if touch.view is UIButton { return false }
        return true
    }

    // MARK: - 手势处理

    @objc private func handleSingleTap(_ tap: UITapGestureRecognizer) {
        guard let browser else { return }
        browser.delegate?.photoBrowser(browser, singleTapWithIndex: browser.currentIndex)
        if configure?.isSingleTapDisabled == true { return }
        isClickDismiss = true
        browserDismiss()
    }

    @objc private func handleDoubleTap(_ tap: UITapGestureRecognizer) {
        guard let browser, let configure else { return }
        browser.delegate?.photoBrowser(browser, doubleTapWithIndex: browser.currentIndex)
        if configure.isDoubleTapZoomDisabled { return }

        guard let photoView = browser.curPhotoView else { return }
        guard let photo = photoView.photo else { return }
        guard photo.finished else { return }
        if photo.isVideo && configure.isVideoZoomDisabled { return }

        photoView.setScrollMaxZoomScale(configure.doubleZoomScale)
        photoView.scrollView.clipsToBounds = false
        if photoView.scrollView.zoomScale > 1.0 {
            photoView.scrollView.setZoomScale(1.0, animated: true)
            photo.isZooming = false
            if photo.isLivePhoto {
                photoView.liveMarkView.isHidden = configure.livePhoto?.isPlaying ?? false
            }
            addPanGesture(true)
        } else {
            let location = tap.location(in: photoView.imageView)
            let zoomRect = frameWith(width: 1, height: 1, center: location)
            photoView.zoom(to: zoomRect, animated: true)
            photo.zoomScale = configure.doubleZoomScale
            photo.isZooming = true
            photo.zoomRect = zoomRect
            if photo.isLivePhoto { photoView.liveMarkView.isHidden = true }
            removePanGesture()
        }
    }

    @objc private func handleLongPress(_ longPress: UILongPressGestureRecognizer) {
        guard let browser else { return }
        if longPress.state == .began {
            browser.delegate?.photoBrowser(browser, longPressWithIndex: browser.currentIndex)
        }
    }

    @objc private func handlePanGesture(_ pan: UIPanGestureRecognizer) {
        guard let photoView = browser?.curPhotoView else { return }
        if photoView.scrollView.zoomScale > 1.0 { return }
        switch configure?.hideStyle {
        case .zoomScale: handlePanZoomScale(pan)
        case .zoomSlide: handlePanZoomSlide(pan)
        default: break
        }
    }

    // MARK: - Private

    private func frameWith(width: CGFloat, height: CGFloat, center: CGPoint) -> CGRect {
        CGRect(x: center.x - width * 0.5, y: center.y - height * 0.5, width: width, height: height)
    }

    private func panGestureScale(_ pan: UIPanGestureRecognizer) -> CGFloat {
        let translation = pan.translation(in: pan.view)
        var scale = abs(translation.y) / (((pan.view?.frame.height ?? 0) - 50) / 2)
        if scale > 1 { scale = 1 }
        if scale < 0 { scale = 0 }
        return scale
    }

    private func handlePanZoomScale(_ pan: UIPanGestureRecognizer) {
        guard let photoView = browser?.curPhotoView, let configure else { return }
        switch pan.state {
        case .began:
            if configure.isUpSlideDismissDisabled { return }
            isPanBegan = true
            photoView.loadingView.isHidden = true
            handlePanBegin()
        case .changed:
            let scale = panGestureScale(pan)
            let translation = pan.translation(in: pan.view)
            if configure.isUpSlideDismissDisabled {
                if translation.y > 0 {
                    if !isPanBegan {
                        isPanBegan = true
                        photoView.loadingView.isHidden = true
                        handlePanBegin()
                    }
                    var s = 1 - scale * 0.5
                    if s < 0.4 { s = 0.4 }
                    photoView.center = CGPoint(x: photoViewCenter.x + translation.x,
                                               y: photoViewCenter.y + translation.y)
                    photoView.transform = CGAffineTransform(scaleX: s, y: s)
                    browserChangeAlpha(1 - scale * scale)
                } else if translation.y < 0 {
                    if !isPanBegan { return }
                    photoView.center = CGPoint(x: photoViewCenter.x + translation.x,
                                               y: photoViewCenter.y + translation.y)
                }
            } else {
                var s = 1 - scale * 0.5
                if s < 0.4 { s = 0.4 }
                photoView.center = CGPoint(x: photoViewCenter.x + translation.x,
                                           y: photoViewCenter.y + translation.y)
                photoView.transform = CGAffineTransform(scaleX: s, y: s)
                browserChangeAlpha(1 - scale * scale)
            }
        case .ended, .cancelled:
            if !isPanBegan { return }
            isPanBegan = false
            let scale = panGestureScale(pan)
            let translation = pan.translation(in: pan.view)
            if translation.y < 0 && configure.isUpSlideDismissDisabled {
                browserCancelDismiss(); return
            }
            if scale > configure.scaleDismissProgressThreshold {
                gestureDelegate?.browserDidDisappear()
                browserZoomDismiss()
            } else {
                browserCancelDismiss()
            }
        default: break
        }
    }

    private func handlePanZoomSlide(_ pan: UIPanGestureRecognizer) {
        guard let photoView = browser?.curPhotoView, let configure else { return }
        let translation = pan.translation(in: pan.view)
        let velocity = pan.velocity(in: pan.view)
        switch pan.state {
        case .began:
            if configure.isUpSlideDismissDisabled { return }
            isPanBegan = true
            photoView.loadingView.isHidden = true
            handlePanBegin()
        case .changed:
            if configure.isUpSlideDismissDisabled {
                if translation.y > 0 {
                    if !isPanBegan {
                        isPanBegan = true
                        photoView.loadingView.isHidden = true
                        handlePanBegin()
                    }
                    photoView.transform = CGAffineTransform(translationX: 0, y: translation.y)
                    let percent = 1 - abs(translation.y) / (pan.view?.frame.height ?? 1) * 0.5
                    browserChangeAlpha(percent)
                } else if translation.y < 0 {
                    if !isPanBegan { return }
                    photoView.transform = CGAffineTransform(translationX: 0, y: translation.y)
                }
            } else {
                photoView.transform = CGAffineTransform(translationX: 0, y: translation.y)
                let percent = 1 - abs(translation.y) / (pan.view?.frame.height ?? 1) * 0.5
                browserChangeAlpha(percent)
            }
        case .ended, .cancelled:
            if !isPanBegan { return }
            isPanBegan = false
            if translation.y < 0 && configure.isUpSlideDismissDisabled {
                browserCancelDismiss(); return
            }
            if abs(translation.y) > configure.slideDismissDistanceThreshold ||
                abs(velocity.y) > configure.slideDismissVelocityThreshold {
                gestureDelegate?.browserDidDisappear()
                browserSlideDismiss(translation)
            } else {
                browserCancelDismiss()
            }
        default: break
        }
    }

    private func handlePanBegin() {
        guard let photoView = browser?.curPhotoView, let configure else { return }
        photoView.imageView.clipsToBounds = true
        photoView.clipsToBounds = false
        if configure.isHideSourceView { photoView.photo?.sourceImageView?.alpha = 0 }
        gestureDelegate?.browserWillDisappear()
        photoViewCenter = photoView.center
        dismissPhotoViewCenter = photoView.center

        if configure.isPush, let fromVC = configure.fromVC,
           let b = self.browser, let superview = b.view.superview {
            guard let view: UIView = fromVC.view else { return }
            view.frame = b.view.frame
            superview.addSubview(view)
            superview.insertSubview(view, belowSubview: b.view)
        }

        if configure.isShowStatusBarWhenPan {
            isStatusBarShowing = configure.isStatusBarShow
            browser?.setStatusBarShow(true)
        }
        guard let browser else { return }
        browser.delegate?.photoBrowser(browser, panBeginWithIndex: browser.currentIndex)
    }

    private func browserCancelDismiss() {
        guard let photoView = browser?.curPhotoView, let configure, let browser else { return }
        dismissPhotoViewCenter = nil
        photoView.photo?.sourceImageView?.alpha = 1.0
        UIView.animate(withDuration: configure.animDuration, animations: {
            if configure.hideStyle == .zoomScale { photoView.center = self.photoViewCenter }
            photoView.transform = .identity
            self.browserChangeAlpha(1)
        }, completion: { [weak self] _ in
            photoView.loadingView.isHidden = false
            photoView.imageView.clipsToBounds = false
            self?.gestureDelegate?.browserCancelDisappear()
            if configure.isShowStatusBarWhenPan && !(self?.isStatusBarShowing ?? false) {
                browser.setStatusBarShow(false)
            }
            if configure.isPush { configure.fromVC?.view.removeFromSuperview() }
            browser.delegate?.photoBrowser(browser, panEndedWithIndex: browser.currentIndex, willDisappear: false)
        })
    }
}
