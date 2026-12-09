//
//  XXPhotoBrowserHandler.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 浏览器显示/消失动画处理基类
//

import Foundation
import UIKit

open class XXPhotoBrowserHandler: NSObject {

    /// 弱引用的浏览器类
    public weak var browser: XXPhotoBrowser? {
        didSet { if let browser { configure = browser.configure } }
    }
    /// 配置
    public weak var configure: XXPhotoBrowserConfigure?

    /// 截图
    public var captureImage: UIImage?
    /// 状态栏显示模式
    public var statusBarAppearance = true
    /// 原始状态栏样式
    public var originStatusBarStyle: UIStatusBarStyle = .default
    /// 状态栏显示隐藏处理
    public var isStatusBarShowing = false
    /// 记录browser是否显示
    public var isShow = false
    /// 记录browser是否走了viewWillAppear方法
    public var isAppeared = false
    /// 调用selectedPhoto方法是否需要动画
    public var isAnimated = false
    public var isRecover = false
    /// 子类使用：XXPhotoGestureHandler
    public var isDismiss = false
    /// 手势拖动前 photoView 的中心，用于缩放消失时在动画内复位父视图 transform/center
    public var dismissPhotoViewCenter: CGPoint?

    internal var hasPlayBtn = false
    internal var hasLiveMarkView = false

    public override init() {
        super.init()
        initValue()
    }

    private func initValue() {
        originStatusBarStyle = UIApplication.shared.statusBarStyle
        let info = Bundle.main.infoDictionary
        let hasKey = info?.keys.contains("UIViewControllerBasedStatusBarAppearance") ?? false
        let appearance = (info?["UIViewControllerBasedStatusBarAppearance"] as? Bool) ?? false
        statusBarAppearance = (hasKey && appearance) || !hasKey
    }

    // MARK: - 显示

    public func showFromVC(_ vc: UIViewController) {
        guard let configure, let browser else { return }
        configure.fromVC = vc
        if configure.isPush {
            browser.hidesBottomBarWhenPushed = true
            if configure.showStyle == .pushZoom {
                vc.navigationController?.pushViewController(browser, animated: false)
            } else {
                vc.navigationController?.pushViewController(browser, animated: true)
            }
        } else {
            var presentVC: UIViewController = browser
            if configure.isNeedNavigationController {
                presentVC = UINavigationController(rootViewController: browser)
            }
            presentVC.modalPresentationCapturesStatusBarAppearance = true
            presentVC.modalPresentationStyle = .custom
            presentVC.modalTransitionStyle = .coverVertical
            vc.present(presentVC, animated: false)
        }
    }

    public func browserShow() {
        guard let style = configure?.showStyle else { return }
        switch style {
        case .none: browserNoneShow()
        case .push: browserPushShow()
        case .zoom: browserZoomShow()
        case .pushZoom: browserPushZoomShow()
        }
    }

    private func browserNoneShow() {
        guard let browser, let configure else { return }
        browser.view.alpha = 0
        browserChangeAlpha(1)
        UIView.animate(withDuration: configure.animDuration, animations: {
            browser.view.alpha = 1.0
        }, completion: { [weak self] _ in
            self?.isShow = true
            self?.browser?.browserFirstAppear()
        })
    }

    private func browserPushShow() {
        browserChangeAlpha(1)
        isShow = true
        browser?.browserFirstAppear()
    }

    private func browserPushZoomShow() { browserZoomShow() }

    private func browserZoomShow() {
        guard let browser, let configure, let photoView = browser.curPhotoView,
              let photo = browser.curPhoto else { return }

        var endRect: CGRect = .zero
        if photoView.imageView.image != nil {
            endRect = photoView.imageView.frame
        } else if photo.sourceFrame == .zero {
            endRect = photoView.imageView.frame
        } else {
            let viewW = browser.view.bounds.width
            let viewH = browser.view.bounds.height
            let w = viewW
            // bug fixed：#43 CALayer position contains NaN
            let h = photo.sourceFrame.size.width == 0 ? viewH : (w * photo.sourceFrame.size.height / photo.sourceFrame.size.width)
            endRect = CGRect(x: 0, y: (viewH - h) / 2, width: w, height: h)
        }

        var sourceRect = photo.sourceFrame
        if sourceRect == .zero {
            if let sourceImageView = photo.sourceImageView,
               let superview = sourceImageView.superview {
                sourceRect = superview.convert(sourceImageView.frame, to: photoView)
            } else {
                let w = browser.view.frame.width
                let h = browser.view.frame.height
                sourceRect = CGRect(x: (w - 1) / 2, y: (h - 1) / 2, width: 1, height: 1)
            }
        }
        if configure.isAdaptiveSafeArea {
            sourceRect.origin.y -= (XXSafeTopSpace() + XXSafeBottomSpace()) * 0.5
        }

        photoView.imageView.frame = sourceRect
        photoView.imageView.clipsToBounds = true
        photoView.updateFrame()
        browserChangeAlpha(0)
        if photo.isVideo && !photoView.playBtn.isHidden {
            photoView.playBtn.isHidden = true
            hasPlayBtn = true
        }
        if photo.isLivePhoto && !photoView.liveMarkView.isHidden {
            photoView.liveMarkView.isHidden = true
            hasLiveMarkView = true
        }

        UIView.animate(withDuration: configure.animDuration, animations: {
            photoView.imageView.frame = endRect
            photoView.updateFrame()
            self.browserChangeAlpha(1)
        }, completion: { [weak self] _ in
            photoView.imageView.clipsToBounds = false
            self?.isShow = true
            if self?.hasPlayBtn == true { photoView.playBtn.isHidden = false }
            if self?.hasLiveMarkView == true { photoView.liveMarkView.isHidden = false }
            self?.browser?.browserFirstAppear()
        })
    }

    // MARK: - 消失

    public func browserDismiss() {
        guard let configure, let browser else { return }

        if let photoView = browser.curPhotoView, let photo = photoView.photo {
            if photo.isLivePhoto { photoView.liveMarkView.isHidden = true }
            if photo.isVideo {
                photoView.playBtn.isHidden = true
                browser.progressView?.isHidden = true
            }
        }

        if configure.isPush {
            isDismiss = true
            browser.removeRotationObserver()
            browser.photoScrollView.clipsToBounds = true
            browser.navigationController?.popViewController(animated: true)
        } else {
            browser.setStatusBarShow(true)
            if configure.hideStyle == .none {
                browserDismissNone()
            } else {
                DispatchQueue.main.async { [weak self] in self?.recoverAnimation() }
            }
        }
    }

    private func recoverAnimation() {
        guard let browser, let configure else { return }
        let orientation = UIDevice.current.orientation
        let screenBounds = UIScreen.main.bounds
        let isLandscape = orientation.isLandscape

        if !configure.isFollowSystemRotation &&
            browser.supportedInterfaceOrientations == .portrait && isLandscape {
            isRecover = true
            UIView.animate(withDuration: configure.animDuration, animations: {
                browser.contentView.transform = .identity
                let width = min(screenBounds.width, screenBounds.height)
                let height = max(screenBounds.width, screenBounds.height)
                browser.contentView.bounds = CGRect(x: 0, y: 0, width: width, height: height)
                browser.contentView.center = browser.view.center
                browser.view.setNeedsLayout()
                browser.view.layoutIfNeeded()
                browser.layoutSubviewsCore()
            }, completion: { [weak self] _ in
                self?.isRecover = false
                self?.browserZoomDismiss()
            })
        } else {
            browserZoomDismiss()
        }
    }

    func browserZoomDismiss() {
        guard let browser, let configure, let photoView = browser.curPhotoView else { return }

        photoView.imageView.clipsToBounds = true
        photoView.scrollView.clipsToBounds = false
        photoView.clipsToBounds = false
        guard let photo = photoView.photo else { return }

        // 滑动消失时 photoView 仍带着 pan 的 transform / center 偏移。
        // 目标 rect 必须按无 transform 的坐标系计算，并在同一个动画块里复位父视图，
        // 否则图片会叠加 pan 缩放落到错误位置（点击消失没有该 transform，所以表现正常）。
        let dismissCenter = dismissPhotoViewCenter
        dismissPhotoViewCenter = nil
        let panTransform = photoView.transform
        let panCenter = photoView.center
        if let dismissCenter {
            photoView.transform = .identity
            photoView.center = dismissCenter
        }

        var hasOrigin = true
        if photo.sourceImageView == nil {
            hasOrigin = false
        } else {
            let screenBounds = UIScreen.main.bounds
            var originRect = photo.sourceFrame
            if originRect == .zero,
               let superview = photo.sourceImageView?.superview,
               let sourceImageView = photo.sourceImageView {
                originRect = superview.convert(sourceImageView.frame, to: nil)
            }
            if !screenBounds.intersects(originRect) { hasOrigin = false }
        }
        if !hasOrigin {
            if let dismissCenter {
                photoView.transform = panTransform
                photoView.center = panCenter
            }
            browserDismissNone()
            return
        }

        if configure.isHideSourceView { photo.sourceImageView?.alpha = 0 }

        var sourceRect = photo.sourceFrame
        if sourceRect == .zero,
           let superview = photo.sourceImageView?.superview,
           let sourceImageView = photo.sourceImageView {
            sourceRect = superview.convert(sourceImageView.frame, to: photoView)
        }
        if configure.isAdaptiveSafeArea {
            sourceRect.origin.y -= (XXSafeTopSpace() + XXSafeBottomSpace()) * 0.5
        }
        sourceRect.origin.x += photoView.scrollView.contentOffset.x
        sourceRect.origin.y += photoView.scrollView.contentOffset.y

        // 测量完目标 rect 后恢复手势状态，动画块内再与 transform 一起复位，避免首帧跳变
        if let dismissCenter {
            photoView.transform = panTransform
            photoView.center = panCenter
        }

        if let image = photo.sourceImageView?.image { photoView.imageView.image = image }

        photoView.imageView.contentMode = photo.sourceImageView?.contentMode ?? .scaleAspectFill
        photoView.playBtn.isHidden = true
        photoView.liveMarkView.isHidden = true
        UIView.animate(withDuration: configure.animDuration, animations: {
            if let dismissCenter {
                photoView.center = dismissCenter
                photoView.transform = .identity
            }
            photoView.player?.videoPlayView?.alpha = 0
            photoView.imageView.frame = sourceRect
            photoView.updateFrame()
            self.browserChangeAlpha(0)
        }, completion: { [weak self] _ in
            self?.dismissAnimated(false)
        })
    }

    func browserSlideDismiss(_ point: CGPoint) {
        guard let browser, let configure, let photoView = browser.curPhotoView else { return }
        let throwToTop = point.y < 0
        let toTranslationY: CGFloat = throwToTop
            ? -(photoView.superview?.frame.height ?? 0)
            : (photoView.superview?.frame.height ?? 0)
        let dismissCenter = dismissPhotoViewCenter
        dismissPhotoViewCenter = nil
        photoView.playBtn.isHidden = true
        photoView.liveMarkView.isHidden = true
        UIView.animate(withDuration: configure.animDuration, animations: {
            if let dismissCenter {
                photoView.center = dismissCenter
                photoView.transform = .identity
            }
            photoView.imageView.transform = CGAffineTransform(translationX: 0, y: toTranslationY)
            self.browserChangeAlpha(0)
        }, completion: { [weak self] _ in
            self?.dismissAnimated(configure.hideStyle == .zoomSlide)
        })
    }

    func browserDismissNone() {
        guard let browser, let configure, let photoView = browser.curPhotoView else { return }
        let photo = photoView.photo
        if configure.isHideSourceView { photo?.sourceImageView?.alpha = 0 }
        photoView.playBtn.isHidden = true
        photoView.liveMarkView.isHidden = true
        UIView.animate(withDuration: configure.animDuration, animations: {
            photoView.imageView.alpha = 0
            self.browserChangeAlpha(0)
        }, completion: { [weak self] _ in
            self?.dismissAnimated(configure.hideStyle == .zoomSlide)
        })
    }

    func dismissAnimated(_ animated: Bool) {
        guard let browser, let configure else { return }
        let photo = browser.curPhotoView?.photo
        if animated && !configure.isPush {
            UIView.animate(withDuration: configure.animDuration) {
                photo?.sourceImageView?.alpha = 1.0
            }
        } else {
            photo?.sourceImageView?.alpha = 1.0
        }

        browser.removeRotationObserver()
        if !statusBarAppearance {
            UIApplication.shared.statusBarStyle = originStatusBarStyle
        }
        isDismiss = true

        if configure.isPush {
            browser.navigationController?.popViewController(animated: false)
        } else {
            browser.dismiss(animated: false)
        }

        browser.delegate?.photoBrowser(browser, panEndedWithIndex: browser.currentIndex, willDisappear: true)
    }

    public func browserChangeAlpha(_ alpha: CGFloat) {
        guard let browser, let configure else { return }
        if alpha != 0 && alpha != 1 {
            browser.delegate?.photoBrowser(browser, panChangeWithIndex: browser.currentIndex, progress: alpha)
        }
        let bg = configure.bgColor ?? .black
        browser.view.backgroundColor = bg.withAlphaComponent(alpha)
        for subview in browser.coverViews ?? [] { subview.alpha = alpha }
    }
}
