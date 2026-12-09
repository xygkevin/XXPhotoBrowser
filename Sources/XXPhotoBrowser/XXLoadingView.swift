//
//  XXLoadingView.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 加载动画视图
//

import Foundation
import UIKit

open class XXLoadingView: UIView, CAAnimationDelegate {

    /// 动画 layer
    private var animatedLayerStorage: CAShapeLayer?
    /// 半径 layer
    private var backgroundLayerStorage: CAShapeLayer?
    private var loadingStyle: XXLoadingStyle
    private var completion: ((XXLoadingView, Bool) -> Void)?
    private var isLoading = false

    private var animatedLayer: CAShapeLayer? {
        get { animatedLayerStorage }
        set { animatedLayerStorage = newValue }
    }
    private var backgroundLayer: CAShapeLayer? {
        get { backgroundLayerStorage }
        set { backgroundLayerStorage = newValue }
    }

    public var failStyle: XXPhotoBrowserFailStyle = .onlyText

    public lazy var centerButton: UIButton = {
        let btn = UIButton()
        let btnWH = radius * 2 - lineWidth
        btn.bounds = CGRect(x: 0, y: 0, width: btnWH, height: btnWH)
        btn.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        btn.layer.cornerRadius = btnWH * 0.5
        btn.layer.masksToBounds = true
        return btn
    }()

    /// 线条宽度：默认4
    public var lineWidth: CGFloat = 4 {
        didSet {
            if loadingStyle != .determinateSector { animatedLayer?.lineWidth = lineWidth }
            backgroundLayer?.lineWidth = lineWidth
            setNeedsLayout()
        }
    }
    /// 圆弧半径：默认24
    public var radius: CGFloat = 24 {
        didSet {
            if radius != oldValue {
                animatedLayer?.removeFromSuperlayer()
                animatedLayer = nil
                backgroundLayer?.removeFromSuperlayer()
                backgroundLayer = nil
            }
            setNeedsLayout()
        }
    }
    /// 圆弧的背景颜色：默认半透明黑色
    public var bgColor: UIColor = UIColor.black.withAlphaComponent(0.5) {
        didSet { backgroundLayer?.strokeColor = bgColor.cgColor }
    }
    /// 进度的颜色：默认白色
    public var strokeColor: UIColor = .white {
        didSet { animatedLayer?.strokeColor = strokeColor.cgColor }
    }
    /// 进度
    public var progress: CGFloat = 0 {
        didSet {
            if progress != 0 { backgroundLayer?.isHidden = false }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            animatedLayer?.strokeEnd = progress
            CATransaction.commit()
            progressChange?(self, progress)
        }
    }
    public var failText: String? {
        didSet { if let failText { failureLabel?.text = failText } }
    }
    public var failImage: UIImage? {
        didSet { if let failImage { failureImgView?.image = failImage } }
    }
    public var progressChange: ((XXLoadingView, CGFloat) -> Void)?
    public var tapToReload: (() -> Void)?

    public class func loadingView(withFrame frame: CGRect, style: XXLoadingStyle) -> XXLoadingView {
        XXLoadingView(frame: frame, loadingStyle: style)
    }

    public init(frame: CGRect, loadingStyle: XXLoadingStyle) {
        self.loadingStyle = loadingStyle
        super.init(frame: frame)
        backgroundColor = .clear
        lineWidth = 4
        radius = 24
        bgColor = UIColor.black.withAlphaComponent(0.5)
        strokeColor = .white
        addSubview(centerButton)
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapGestureAction(_:)))
        addGestureRecognizer(tap)
    }

    required public init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    open override func layoutSubviews() {
        super.layoutSubviews()
        let btnWH = radius * 2 - lineWidth
        centerButton.bounds = CGRect(x: 0, y: 0, width: btnWH, height: btnWH)
        centerButton.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        centerButton.layer.cornerRadius = btnWH * 0.5
        centerButton.layer.masksToBounds = true

        switch failStyle {
        case .onlyText:
            failureLabel?.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        case .onlyImage:
            failureImgView?.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        case .imageAndText:
            guard let img = failureImgView, let text = failureLabel else { break }
            var imgF = img.frame
            var textF = text.frame
            imgF.origin.y = (bounds.height - imgF.height - 10 - textF.height) / 2
            img.frame = imgF
            textF.origin.y = imgF.origin.y + imgF.height + 10
            text.frame = textF
            img.center.x = bounds.width * 0.5
            text.center.x = bounds.width * 0.5
        case .custom:
            break
        }
        layoutAnimatedLayer()
    }

    open override func willMove(toSuperview newSuperview: UIView?) {
        if newSuperview == nil {
            animatedLayer?.removeFromSuperlayer()
            animatedLayer = nil
            backgroundLayer?.removeFromSuperlayer()
            backgroundLayer = nil
        }
    }

    private func layoutAnimatedLayer() {
        guard let layer = backgroundLayer else { return }
        let viewW = bounds.width, viewH = bounds.height
        let layerW = layer.bounds.width, layerH = layer.bounds.height
        let widthDiff = viewW - layerW, heightDiff = viewH - layerH
        let position = CGPoint(x: viewW - layerW * 0.5 - widthDiff * 0.5,
                               y: viewH - layerH * 0.5 - heightDiff * 0.5)
        layer.position = position
        backgroundLayer?.position = position
        animatedLayer?.position = position
    }

    // MARK: - Layer 构建

    private func ensureLayers() {
        if animatedLayer == nil {
            animatedLayer = makeAnimatedLayer()
        }
        if backgroundLayer == nil {
            backgroundLayer = makeBackgroundLayer()
        }
    }

    private func makeAnimatedLayer() -> CAShapeLayer {
        let arcCenter = layerCenter()
        let layer = CAShapeLayer()
        layer.contentsScale = UIScreen.main.scale
        layer.frame = CGRect(x: 0, y: 0, width: arcCenter.x * 2, height: arcCenter.y * 2)
        layer.fillColor = UIColor.clear.cgColor
        layer.strokeColor = strokeColor.cgColor
        layer.lineWidth = lineWidth
        layer.lineCap = .round
        layer.lineJoin = .bevel
        switch loadingStyle {
        case .indeterminate: setupIndeterminateAnim(layer)
        case .indeterminateMask: setupIndeterminateMaskAnim(layer)
        case .determinate: setupDeterminateAnim(layer)
        case .determinateSector: setupDeterminateFullAnim(layer)
        case .custom: break
        }
        return layer
    }

    private func makeBackgroundLayer() -> CAShapeLayer {
        let arcCenter = layerCenter()
        let path = UIBezierPath(arcCenter: arcCenter, radius: radius,
                                startAngle: -CGFloat.pi / 2, endAngle: CGFloat.pi + CGFloat.pi / 2,
                                clockwise: true)
        let layer = CAShapeLayer()
        layer.contentsScale = UIScreen.main.scale
        layer.frame = CGRect(x: 0, y: 0, width: arcCenter.x * 2, height: arcCenter.y * 2)
        layer.fillColor = UIColor.clear.cgColor
        layer.strokeColor = bgColor.cgColor
        layer.lineWidth = lineWidth
        layer.lineCap = .round
        layer.lineJoin = .bevel
        layer.path = path.cgPath
        layer.strokeEnd = 1.0
        return layer
    }

    private var failureLabel: UILabel?
    private var failureImgView: UIImageView?

    private func ensureFailureLabel() -> UILabel {
        if let failureLabel { return failureLabel }
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 16)
        label.textColor = .white
        label.text = failText ?? "图片加载失败"
        label.textAlignment = .center
        label.sizeToFit()
        label.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        failureLabel = label
        return label
    }

    private func ensureFailureImgView() -> UIImageView {
        if let failureImgView { return failureImgView }
        let imgView = UIImageView()
        imgView.image = failImage ?? XXPhotoBrowserImage("loading_error")
        imgView.sizeToFit()
        imgView.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        failureImgView = imgView
        return imgView
    }

    private func setupIndeterminateAnim(_ layer: CAShapeLayer) {
        let path = UIBezierPath(arcCenter: layerCenter(), radius: radius,
                                startAngle: -CGFloat.pi / 2,
                                endAngle: CGFloat.pi / 2 - CGFloat.pi / 4, clockwise: true)
        layer.path = path.cgPath
    }

    private func setupIndeterminateMaskAnim(_ layer: CAShapeLayer) {
        let path = UIBezierPath(arcCenter: layerCenter(), radius: radius,
                                startAngle: CGFloat.pi * 3 / 2,
                                endAngle: CGFloat.pi / 2 + CGFloat.pi * 5, clockwise: true)
        layer.path = path.cgPath
        let maskLayer = CALayer()
        maskLayer.contents = XXPhotoBrowserImage("angle-mask")?.cgImage
        maskLayer.frame = layer.bounds
        layer.mask = maskLayer
    }

    private func setupDeterminateAnim(_ layer: CAShapeLayer) {
        let path = UIBezierPath(arcCenter: layerCenter(), radius: radius,
                                startAngle: -CGFloat.pi / 2,
                                endAngle: CGFloat.pi + CGFloat.pi / 2, clockwise: true)
        layer.path = path.cgPath
        layer.strokeEnd = 0
    }

    private func setupDeterminateFullAnim(_ layer: CAShapeLayer) {
        let arcCenter = layerCenter()
        layer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        layer.fillColor = UIColor.clear.cgColor
        let r = radius - 3
        layer.lineWidth = r
        layer.strokeStart = 0
        layer.strokeEnd = 0
        layer.lineCap = .butt
        layer.lineJoin = .miter
        let pathRect = CGRect(x: (arcCenter.x * 2 - r) / 2, y: (arcCenter.y * 2 - r) / 2, width: r, height: r)
        let path = UIBezierPath(roundedRect: pathRect, cornerRadius: r)
        layer.path = path.cgPath
    }

    open override func sizeThatFits(_ size: CGSize) -> CGSize {
        let wh = (radius + lineWidth * 0.5 + 5) * 2
        return CGSize(width: wh, height: wh)
    }

    private func layerCenter() -> CGPoint {
        let xy = radius + lineWidth * 0.5 + 5
        return CGPoint(x: xy, y: xy)
    }

    @objc private func tapGestureAction(_ tap: UITapGestureRecognizer) {
        tapToReload?()
    }

    // MARK: - Public

    public func startLoading() {
        if isLoading { return }
        isLoading = true
        failureLabel?.removeFromSuperview()
        failureLabel = nil
        failureImgView?.removeFromSuperview()
        failureImgView = nil
        ensureLayers()
        if let bg = backgroundLayer { layer.addSublayer(bg) }
        if let ani = animatedLayer { layer.addSublayer(ani) }
        layoutAnimatedLayer()

        switch loadingStyle {
        case .indeterminate:
            let rotate = CABasicAnimation(keyPath: "transform.rotation.z")
            rotate.timingFunction = CAMediaTimingFunction(name: .linear)
            rotate.fromValue = 0
            rotate.toValue = CGFloat.pi * 2
            rotate.duration = 0.8
            rotate.repeatCount = .infinity
            rotate.isRemovedOnCompletion = false
            animatedLayer?.add(rotate, forKey: nil)
        case .indeterminateMask:
            let duration: TimeInterval = 1
            let linear = CAMediaTimingFunction(name: .linear)
            let animation = CABasicAnimation(keyPath: "transform.rotation")
            animation.fromValue = 0
            animation.toValue = CGFloat.pi * 2
            animation.duration = duration
            animation.timingFunction = linear
            animation.isRemovedOnCompletion = false
            animation.repeatCount = .infinity
            animation.fillMode = .forwards
            animation.autoreverses = false
            animatedLayer?.mask?.add(animation, forKey: "rotate")

            let group = CAAnimationGroup()
            group.duration = duration
            group.repeatCount = .infinity
            group.isRemovedOnCompletion = false
            group.timingFunction = linear
            let start = CABasicAnimation(keyPath: "strokeStart")
            start.fromValue = 0.015
            start.toValue = 0.515
            let end = CABasicAnimation(keyPath: "strokeEnd")
            end.fromValue = 0.485
            end.toValue = 0.985
            group.animations = [start, end]
            animatedLayer?.add(group, forKey: "progress")
        case .determinateSector:
            backgroundLayer?.isHidden = true
        default:
            break
        }
    }

    public func stopLoading() {
        isLoading = false
        hideLoadingView()
    }

    public func showFailure() {
        isLoading = false
        animatedLayer?.removeFromSuperlayer(); animatedLayer = nil
        backgroundLayer?.removeFromSuperlayer(); backgroundLayer = nil
        layer.removeAllAnimations()
        switch failStyle {
        case .onlyText: addSubview(ensureFailureLabel())
        case .onlyImage: addSubview(ensureFailureImgView())
        case .imageAndText:
            let img = ensureFailureImgView(), text = ensureFailureLabel()
            addSubview(text); addSubview(img)
            var imgF = img.frame, textF = text.frame
            imgF.origin.y = (bounds.height - imgF.height - 10 - textF.height) / 2
            img.frame = imgF
            textF.origin.y = imgF.origin.y + imgF.height + 10
            text.frame = textF
        case .custom: break
        }
    }

    public func hideFailure() {
        isLoading = false
        animatedLayer?.removeFromSuperlayer(); animatedLayer = nil
        backgroundLayer?.removeFromSuperlayer(); backgroundLayer = nil
        layer.removeAllAnimations()
        failureLabel?.removeFromSuperview()
        failureImgView?.removeFromSuperview()
    }

    public func hideLoadingView() {
        animatedLayer?.removeFromSuperlayer(); animatedLayer = nil
        backgroundLayer?.removeFromSuperlayer(); backgroundLayer = nil
        layer.removeAllAnimations()
        removeFromSuperview()
    }

    public func removeAnimation() {
        animatedLayer?.removeFromSuperlayer(); animatedLayer = nil
        backgroundLayer?.removeFromSuperlayer(); backgroundLayer = nil
        layer.removeAllAnimations()
    }

    public func animationDidStop(_ anim: CAAnimation, finished flag: Bool) {
        completion?(self, flag)
    }
}
