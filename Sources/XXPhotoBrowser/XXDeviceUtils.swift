//
//  XXDeviceUtils.swift
//  XXPhotoBrowser
//
//  Swift 版本 - UIDevice / UIImage / UIScrollView 扩展及 Bundle 资源加载
//

import Foundation
import UIKit
import ObjectiveC

// MARK: - 全局便捷函数（替代 OC 宏）

/// 判断是否是刘海屏
public func XXIsiPhoneX() -> Bool { UIDevice.xx_isNotchedScreen() }
/// 底部/顶部安全区域
public func XXSafeTopSpace() -> CGFloat { UIDevice.xx_safeAreaTop() }
public func XXSafeBottomSpace() -> CGFloat { UIDevice.xx_safeAreaBottom() }
/// 加载本地 bundle 图片
public func XXPhotoBrowserImage(_ name: String) -> UIImage? { UIImage.xxbrowser_imageNamed(name) }

// MARK: - UIDevice

public extension UIDevice {

    /// 安全区域
    static func xx_safeAreaInsets() -> UIEdgeInsets {
        var safeAreaInsets = UIEdgeInsets.zero
        if #available(iOS 11.0, *) {
            var window = xx_getKeyWindow()
            if window == nil {
                // keyWindow还没创建时，通过创建临时window获取安全区域
                let temp = UIWindow(frame: UIScreen.main.bounds)
                if temp.safeAreaInsets.bottom <= 0 {
                    temp.rootViewController = UIViewController()
                }
                window = temp
            }
            if let window { safeAreaInsets = window.safeAreaInsets }
        }
        return safeAreaInsets
    }

    static func xx_safeAreaTop() -> CGFloat {
        xx_isNotchedScreen() ? xx_safeAreaInsets().top : 0
    }

    static func xx_safeAreaBottom() -> CGFloat {
        xx_isNotchedScreen() ? xx_safeAreaInsets().bottom : 0
    }

    static func xx_statusBarFrame() -> CGRect {
        var statusBarFrame = CGRect.zero
        if #available(iOS 13.0, *) {
            statusBarFrame = xx_getKeyWindow()?.windowScene?.statusBarManager?.statusBarFrame ?? .zero
        }
        if statusBarFrame == .zero {
            statusBarFrame = UIApplication.shared.statusBarFrame
        }
        if statusBarFrame == .zero {
            let h: CGFloat = xx_isNotchedScreen() ? 44 : 20
            statusBarFrame = CGRect(x: 0, y: 0,
                                    width: xx_getKeyWindow()?.bounds.width ?? UIScreen.main.bounds.width,
                                    height: h)
        }
        return statusBarFrame
    }

    static func xx_isMac() -> Bool {
        if #available(iOS 14.0, *) {
            return ProcessInfo.processInfo.isiOSAppOnMac || ProcessInfo.processInfo.isMacCatalystApp
        }
        if #available(iOS 13.0, *) {
            return ProcessInfo.processInfo.isMacCatalystApp
        }
        return false
    }

    /// 获取当前 keyWindow
    static func xx_getKeyWindow() -> UIWindow? {
        var keyWindow: UIWindow?
        if #available(iOS 13.0, *) {
            for scene in UIApplication.shared.connectedScenes {
                guard scene.activationState == .foregroundActive,
                      let windowScene = scene as? UIWindowScene else { continue }
                for window in windowScene.windows where window.isKeyWindow {
                    keyWindow = window
                    break
                }
            }
        }
        if keyWindow == nil {
            if let window = UIApplication.shared.keyWindow,
               window.bounds == UIScreen.main.bounds {
                keyWindow = window
            }
        }
        return keyWindow
    }

    /// 判断是否是刘海屏
    static func xx_isNotchedScreen() -> Bool {
        struct Cache { static var result: Int = -1 }
        if Cache.result < 0 {
            if #available(iOS 12.0, *) {
                var bottom: CGFloat = 0
                // iPhone、iPad 均可通过 UIScreen 的 _peripheryInsets 返回值区分
                let sel = NSSelectorFromString("_" + "periphery" + "Insets")
                if let inset = xx_perform(selector: sel, on: UIScreen.main) {
                    bottom = inset.bottom
                }
                if bottom <= 0 {
                    let window = UIWindow(frame: UIScreen.main.bounds)
                    bottom = window.safeAreaInsets.bottom
                    if bottom <= 0 {
                        let vc = XXPortraitViewController()
                        window.rootViewController = vc
                        if vc.view.frame.minY > 20 { bottom = 1 }
                    }
                }
                Cache.result = bottom > 0 ? 1 : 0
            } else {
                Cache.result = xx_is58InchScreen() ? 1 : 0
            }
        }
        return Cache.result > 0
    }

    private static func xx_is58InchScreen() -> Bool {
        struct Cache { static var result: Int = -1 }
        if Cache.result < 0 {
            let w = max(UIScreen.main.bounds.width, UIScreen.main.bounds.height)
            let h = min(UIScreen.main.bounds.width, UIScreen.main.bounds.height)
            Cache.result = (w == 375 && h == 812) ? 1 : 0
        }
        return Cache.result > 0
    }

    /// 通过 NSInvocation 调用返回 UIEdgeInsets 的私有方法
    private static func xx_perform(selector: Selector, on object: NSObject) -> UIEdgeInsets? {
        guard object.responds(to: selector),
              let method = object.method(for: selector) else { return nil }
        typealias Function = @convention(c) (AnyObject, Selector) -> UIEdgeInsets
        let impl = unsafeBitCast(method, to: Function.self)
        return impl(object, selector)
    }
}

/// 强制竖屏的控制器，用于安全区域探测
private final class XXPortraitViewController: UIViewController {
    override var shouldAutorotate: Bool { false }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
}

// MARK: - UIImage

public extension UIImage {

    /// 获取 bundle 图片
    static func xxbrowser_imageNamed(_ name: String) -> UIImage? {
        guard !name.isEmpty else { return nil }
        if let image = UIImage(named: name, in: Bundle.module, compatibleWith: nil) {
            return image
        }
        // 兼容主 bundle
        if let image = UIImage(named: name, in: Bundle.main, compatibleWith: nil) {
            return image
        }
        return nil
    }

    /// 获取 gif 图片（逐帧解析为动图）
    static func xxbrowser_image(with data: Data?) -> UIImage? {
        guard let data else { return nil }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return UIImage(data: data)
        }
        defer { }
        guard let type = CGImageSourceGetType(source) else {
            return UIImage(data: data)
        }
        if type as String != "com.compuserve.gif" {
            return UIImage(data: data)
        }
        let count = CGImageSourceGetCount(source)
        var images = [UIImage]()
        for i in 0..<count {
            if let cg = CGImageSourceCreateImageAtIndex(source, i, nil) {
                images.append(UIImage(cgImage: cg))
            }
        }
        return UIImage.animatedImage(with: images, duration: Double(count) * 0.1)
    }
}

// MARK: - UIScrollView

private var xxGestureHandleEnabledKey: UInt8 = 0

public extension UIScrollView {

    /// 是否启用手势处理功能，默认为NO
    var xx_gestureHandleEnabled: Bool {
        get { objc_getAssociatedObject(self, &xxGestureHandleEnabledKey) as? Bool ?? false }
        set { objc_setAssociatedObject(self, &xxGestureHandleEnabledKey,
                                       newValue as NSNumber, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

}

// MARK: - 返回手势判定（internal）

extension UIScrollView {
    /// 是否为返回手势
    func xx_panBack(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer == panGestureRecognizer else { return false }
        let point = panGestureRecognizer.translation(in: self)
        let state = gestureRecognizer.state
        let locationDistance = UIScreen.main.bounds.width
        if state == .began || state == .possible {
            let location = gestureRecognizer.location(in: self)
            if point.x > 0 && location.x < locationDistance && contentOffset.x <= 0 {
                return true
            }
        }
        return false
    }
}

/// 支持全屏滑动返回的 UIScrollView 子类（替代 OC 分类中重写 gestureRecognizerShouldBegin）
public final class XXPanBackScrollView: UIScrollView {
    public override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if xx_gestureHandleEnabled && xx_panBack(gestureRecognizer) { return false }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }

    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                                  shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        if xx_gestureHandleEnabled && xx_panBack(gestureRecognizer) { return true }
        return false
    }
}
