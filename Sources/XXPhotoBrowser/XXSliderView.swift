//
//  XXSliderView.swift
//  XXPhotoBrowser
//
//  Swift 重写版滑块（内置，替代 OC 版 XXSliderView 依赖）
//  保留 XXProgressView 所需接口：sliderHeight / sliderBtn / delegate /
//  isSliderAllowTapped / maximumTrackTintColor / minimumTrackTintColor / value
//

import Foundation
import UIKit

/// 滑块按钮（支持扩大点击区域）
internal final class XXSliderButton: UIButton {
    var enlargeEdge: UIEdgeInsets = .zero
    private var indicatorView: UIActivityIndicatorView?

    override init(frame: CGRect) {
        super.init(frame: frame)
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.hidesWhenStopped = false
        indicator.isUserInteractionEnabled = false
        indicator.frame = CGRect(x: 0, y: 0, width: 20, height: 20)
        indicator.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
        indicator.isHidden = true
        addSubview(indicator)
        indicatorView = indicator
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        indicatorView?.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        indicatorView?.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
    }

    func showActivityAnim() {
        indicatorView?.isHidden = false
        indicatorView?.startAnimating()
    }
    func hideActivityAnim() {
        indicatorView?.isHidden = true
        indicatorView?.stopAnimating()
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        let rect = CGRect(x: bounds.origin.x - enlargeEdge.left,
                          y: bounds.origin.y - enlargeEdge.top,
                          width: bounds.width + enlargeEdge.left + enlargeEdge.right,
                          height: bounds.height + enlargeEdge.top + enlargeEdge.bottom)
        if rect == bounds { return super.point(inside: point, with: event) }
        return rect.contains(point)
    }
}

/// 自定义滑块视图
internal final class XXSliderView: UIView {

    weak var delegate: XXSliderViewDelegate?

    var maximumTrackTintColor: UIColor = .gray {
        didSet { bgProgressView.backgroundColor = maximumTrackTintColor }
    }
    var minimumTrackTintColor: UIColor = .red {
        didSet { sliderProgressView.backgroundColor = minimumTrackTintColor }
    }
    var bufferTrackTintColor: UIColor = .white {
        didSet { bufferProgressView.backgroundColor = bufferTrackTintColor }
    }

    var value: Float = 0 {
        didSet { applyValue() }
    }
    var bufferValue: Float = 0 {
        didSet { applyBufferValue() }
    }
    var sliderHeight: CGFloat = 3 {
        didSet {
            bgProgressView.frame.size.height = sliderHeight
            bufferProgressView.frame.size.height = sliderHeight
            sliderProgressView.frame.size.height = sliderHeight
        }
    }
    var isSliderAllowTapped = true {
        didSet {
            if isSliderAllowTapped {
                if tapGesture.view == nil { addGestureRecognizer(tapGesture) }
            } else {
                removeGesture(tapGesture)
            }
        }
    }
    var isSliderAllowDragged = false
    var isHideSliderBlock = false {
        didSet { sliderBtn.isHidden = isHideSliderBlock }
    }
    var isSliderBlockAllowTapped = true
    private(set) lazy var sliderBtn: XXSliderButton = {
        let btn = XXSliderButton()
        btn.addTarget(self, action: #selector(sliderTouchBegin(_:)), for: .touchDown)
        btn.addTarget(self, action: #selector(sliderTouchEnded(_:)), for: .touchCancel)
        btn.addTarget(self, action: #selector(sliderTouchEnded(_:)), for: .touchUpInside)
        btn.addTarget(self, action: #selector(sliderTouchEnded(_:)), for: .touchUpOutside)
        btn.addTarget(self, action: #selector(sliderDragMoving(_:)), for: .touchDragInside)
        btn.addTarget(self, action: #selector(sliderDragMoving(_:)), for: .touchDragOutside)
        return btn
    }()

    private let bgProgressView = UIImageView()
    private let bufferProgressView = UIImageView()
    private let sliderProgressView = UIImageView()
    private lazy var tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
    private var touchPoint: CGPoint = .zero
    private var touchValue: Float = 0

    private let kProgressMargin: CGFloat = 2
    private let kSliderBtnWH: CGFloat = 19
    private var ignoreMargin: CGFloat = 0

    override init(frame: CGRect) { super.init(frame: frame); addSubViews() }
    required init?(coder: NSCoder) { super.init(coder: coder); addSubViews() }

    private func addSubViews() {
        backgroundColor = .clear
        sliderBtn.enlargeEdge = UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10)
        for view in [bgProgressView, bufferProgressView, sliderProgressView, sliderBtn] {
            addSubview(view)
        }
        bgProgressView.backgroundColor = maximumTrackTintColor
        bufferProgressView.backgroundColor = bufferTrackTintColor
        sliderProgressView.backgroundColor = minimumTrackTintColor
        [bgProgressView, bufferProgressView, sliderProgressView].forEach {
            $0.contentMode = .scaleAspectFill
            $0.clipsToBounds = true
        }
        bgProgressView.frame = CGRect(x: kProgressMargin, y: 0, width: 0, height: sliderHeight)
        bufferProgressView.frame = bgProgressView.frame
        sliderProgressView.frame = bgProgressView.frame
        sliderBtn.frame = CGRect(x: 0, y: 0, width: kSliderBtnWH, height: kSliderBtnWH)
        addGestureRecognizer(tapGesture)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let bgWidth = sliderBtn.isHidden ? bounds.width : bounds.width - kProgressMargin * 2
        bgProgressView.frame.size.width = bgWidth
        bgProgressView.center.y = bounds.height * 0.5
        bufferProgressView.center.y = bounds.height * 0.5
        sliderProgressView.center.y = bounds.height * 0.5
        sliderBtn.center.y = bounds.height * 0.5
        applyValue()
        applyBufferValue()
    }

    private func applyValue() {
        let bgWidth = bgProgressView.frame.width
        sliderProgressView.frame.size.width = (bgWidth - 2 * ignoreMargin) * CGFloat(value) + ignoreMargin
        sliderBtn.frame.origin.x = (bounds.width - 2 * ignoreMargin - sliderBtn.frame.width) * CGFloat(value) + ignoreMargin
    }

    private func applyBufferValue() {
        let bgWidth = bgProgressView.frame.width
        bufferProgressView.frame.size.width = (bgWidth - 2 * ignoreMargin) * CGFloat(bufferValue) + ignoreMargin
    }

    private func removeGesture(_ gesture: UIGestureRecognizer) {
        if let gestures = gestureRecognizers, gestures.contains(gesture) {
            removeGestureRecognizer(gesture)
        }
    }

    func setBackgroundImage(_ image: UIImage?, for state: UIControl.State) {
        sliderBtn.setBackgroundImage(image, for: state)
        sliderBtn.sizeToFit()
    }
    func setThumbImage(_ image: UIImage?, for state: UIControl.State) {
        sliderBtn.setImage(image, for: state)
        sliderBtn.sizeToFit()
    }
    func showLoading() { sliderBtn.showActivityAnim() }
    func hideLoading() { sliderBtn.hideActivityAnim() }

    // MARK: - Action

    @objc private func sliderTouchBegin(_ btn: UIButton) {
        delegate?.sliderView(self, touchBegan: value)
    }
    @objc private func sliderTouchEnded(_ btn: UIButton) {
        delegate?.sliderView(self, touchEnded: value)
    }
    @objc private func sliderDragMoving(_ btn: UIButton) {
        // XXProgressView 禁用了拖拽(isSliderAllowDragged=NO)，这里保留基础实现
    }
    @objc private func handleTap(_ tap: UITapGestureRecognizer) {
        if !isSliderAllowTapped { return }
        let point = tap.location(in: self)
        if sliderBtn.frame.contains(point) { return }
        var v = Float((point.x - ignoreMargin - bgProgressView.frame.origin.x) /
                      (bgProgressView.frame.width - 2 * ignoreMargin))
        v = min(max(v, 0), 1)
        value = v
        delegate?.sliderView(self, tapped: v)
    }
}
