//
//  XXPhotoRotationHandler.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 屏幕旋转处理
//

import Foundation
import UIKit

open class XXPhotoRotationHandler: XXPhotoBrowserHandler {

    public weak var rotationDelegate: XXPhotoRotationDelegate?

    public var isRotation = false
    public var isLandscape = false
    public var originalOrientation: UIDeviceOrientation = .portrait
    public var currentOrientation: UIDeviceOrientation = .portrait

    private var isGeneratingDeviceOrientation = false
    private var isOrientationNotificationAdded = false
    private var observer: NSObjectProtocol?

    public override init() {
        super.init()
        isGeneratingDeviceOrientation = UIDevice.current.isGeneratingDeviceOrientationNotifications
    }

    deinit {
        removeDeviceOrientationObserver()
    }

    public func addDeviceOrientationObserver() {
        guard configure?.isFollowSystemRotation != true else { return }
        originalOrientation = .portrait
        currentOrientation = .portrait
        if !isOrientationNotificationAdded {
            observer = NotificationCenter.default.addObserver(
                forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
                self?.deviceOrientationDidChange()
            }
            isOrientationNotificationAdded = true
        }
        if isGeneratingDeviceOrientation { return }
        if !UIDevice.current.isGeneratingDeviceOrientationNotifications {
            UIDevice.current.beginGeneratingDeviceOrientationNotifications()
        }
    }

    public func removeDeviceOrientationObserver() {
        guard configure?.isFollowSystemRotation != true else { return }
        if isOrientationNotificationAdded {
            if let observer { NotificationCenter.default.removeObserver(observer) }
            observer = nil
            isOrientationNotificationAdded = false
        }
        if isGeneratingDeviceOrientation { return }
        if UIDevice.current.isGeneratingDeviceOrientationNotifications {
            UIDevice.current.endGeneratingDeviceOrientationNotifications()
        }
    }

    public func deviceOrientationDidChange() {
        guard configure?.isFollowSystemRotation != true else { return }
        guard configure?.isScreenRotateDisabled != true else { return }

        var current = UIDevice.current.orientation
        if current == .unknown || current == .faceUp {
            current = originalOrientation == .unknown ? .portrait : originalOrientation
        }
        if currentOrientation == current { return }
        currentOrientation = current
        isRotation = true

        guard let photoView = browser?.curPhotoView, let photo = photoView.photo else {
            isRotation = false
            return
        }
        photo.isZooming = false
        photo.zoomRect = .zero

        if originalOrientation.isPortrait && current.isLandscape {
            photoView.scrollView.setZoomScale(1.0, animated: true)
        }
        if originalOrientation.isLandscape && current.isPortrait {
            photoView.scrollView.setZoomScale(1.0, animated: true)
        }

        let screenBounds = UIScreen.main.bounds

        if current.isLandscape {
            isLandscape = true
            deviceOrientationChangedDelegate()
            rotationDelegate?.willRotation(true)
            let duration = originalOrientation.isLandscape
                ? 2 * (configure?.animDuration ?? 0.3)
                : (configure?.animDuration ?? 0.3)
            UIView.animate(withDuration: duration, delay: 0,
                           options: [.beginFromCurrentState], animations: {
                let rotation: CGFloat = current == .landscapeRight ? 1.5 : 0.5
                self.browser?.contentView.transform = CGAffineTransform(rotationAngle: .pi * rotation)
                let width = max(screenBounds.width, screenBounds.height)
                let height = min(screenBounds.width, screenBounds.height)
                self.updateBrowser(with: CGRect(x: 0, y: 0, width: width, height: height))
            }, completion: { [weak self] _ in
                self?.originalOrientation = current
                self?.isRotation = false
                self?.rotationDelegate?.didRotation(true)
            })
        } else if current == .portrait {
            isLandscape = false
            deviceOrientationChangedDelegate()
            rotationDelegate?.willRotation(false)
            let duration = configure?.animDuration ?? 0.3
            UIView.animate(withDuration: duration, delay: 0,
                           options: [.beginFromCurrentState], animations: {
                self.browser?.contentView.transform = current == .portrait
                    ? .identity : CGAffineTransform(rotationAngle: .pi)
                let width = min(screenBounds.width, screenBounds.height)
                let height = max(screenBounds.width, screenBounds.height)
                self.updateBrowser(with: CGRect(x: 0, y: 0, width: width, height: height))
            }, completion: { [weak self] _ in
                self?.originalOrientation = current
                self?.isRotation = false
                self?.rotationDelegate?.didRotation(false)
            })
        } else {
            isRotation = false
            isLandscape = false
            browser?.view.setNeedsLayout()
            browser?.view.layoutIfNeeded()
            browser?.layoutSubviewsCore()
            deviceOrientationChangedDelegate()
        }
    }

    public func handleSystemRotation(to size: CGSize) {
        guard configure?.isFollowSystemRotation == true else { return }
        isRotation = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) { [weak self] in
            UIView.animate(withDuration: 0.3, animations: {
                self?.browser?.view.frame = CGRect(x: 0, y: 0, width: size.width, height: size.height)
                self?.updateBrowser(with: CGRect(x: 0, y: 0, width: size.width, height: size.height))
            }, completion: { _ in
                self?.isRotation = false
            })
        }
    }

    private func deviceOrientationChangedDelegate() {
        guard let browser else { return }
        browser.delegate?.photoBrowser(browser, onDeciceChangedWithIndex: browser.currentIndex,
                                       isLandscape: isLandscape)
    }

    private func updateBrowser(with frame: CGRect) {
        browser?.contentView.bounds = frame
        browser?.contentView.center = browser?.view.center ?? .zero
        browser?.view.setNeedsLayout()
        browser?.view.layoutIfNeeded()
        browser?.layoutSubviewsCore()
    }
}
