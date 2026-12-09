//
//  XXProgressView.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 视频进度视图（使用内置 XXSliderView）
//

import Foundation
import UIKit

open class XXProgressView: UIView, XXProgressViewProtocol, XXSliderViewDelegate {

    public weak var browser: XXPhotoBrowser?
    public var progressView: UIView?
    public weak var photo: XXPhoto?

    private lazy var currentLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14)
        label.textColor = .white
        label.text = "00:00"
        return label
    }()
    private lazy var totalLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14)
        label.textColor = .white
        label.text = "00:00"
        return label
    }()
    private lazy var sliderView: XXSliderView = {
        let slider = XXSliderView()
        slider.sliderHeight = 2
        slider.sliderBtn.backgroundColor = .white
        slider.sliderBtn.layer.masksToBounds = true
        slider.delegate = self
        slider.isSliderAllowTapped = false
        slider.maximumTrackTintColor = .gray
        slider.minimumTrackTintColor = .white
        return slider
    }()

    private var totalTime: TimeInterval = 0
    private var isSeeking = false
    private var smallTimer: Timer?

    public override init(frame: CGRect) {
        super.init(frame: frame)
        self.progressView = self
        initUI()
    }
    public convenience init() { self.init(frame: .zero) }
    required public init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func initUI() {
        addSubview(currentLabel)
        addSubview(sliderView)
        addSubview(totalLabel)
        showSmallSlider()
    }

    open override func layoutSubviews() {
        super.layoutSubviews()
        currentLabel.sizeToFit()
        totalLabel.sizeToFit()
        let h = bounds.height
        let totalW = bounds.width
        let margin: CGFloat = 5
        var w = currentLabel.frame.width
        currentLabel.frame = CGRect(x: 0, y: 0, width: w, height: h)
        w = totalLabel.frame.width
        totalLabel.frame = CGRect(x: totalW - w, y: 0, width: w, height: h)
        let x = currentLabel.frame.width + margin
        w = totalW - x - margin - totalLabel.frame.width
        sliderView.frame = CGRect(x: x, y: 0, width: w, height: h)
    }

    // MARK: - XXProgressViewProtocol

    public func updatePlayStatus(_ status: XXVideoPlayerStatus) {}

    public func updateCurrentTime(_ currentTime: TimeInterval, totalTime: TimeInterval) {
        if isSeeking { return }
        self.totalTime = totalTime
        var progress = totalTime == 0 ? 0 : CGFloat(currentTime / totalTime)
        progress = max(0, min(progress, 1))
        sliderView.value = Float(progress)
        currentLabel.text = convertTimeSecond(Int(currentTime))
        totalLabel.text = convertTimeSecond(Int(totalTime))
    }

    public func updateLayout(with frame: CGRect) {
        let width = frame.width
        let height = frame.height
        let centerX = width * 0.5
        var centerY: CGFloat = 0
        if browser?.isLandscape == true {
            centerY = height - 20
        } else {
            centerY = height - 20 - (browser?.configure.isAdaptiveSafeArea == true ? XXSafeBottomSpace() : 0)
        }
        self.bounds = CGRect(x: 0, y: 0, width: width - 60, height: 20)
        self.center = CGPoint(x: centerX, y: centerY)
    }

    // MARK: - XXSliderViewDelegate

    func sliderView(_ sliderView: XXSliderView, touchBegan value: Float) {
        showLargeSlider()
        isSeeking = true
    }

    func sliderView(_ sliderView: XXSliderView, touchEnded value: Float) {
        smallTimer?.invalidate()
        smallTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
            self?.showSmallSlider()
        }
        guard let player = browser?.configure.player else { return }
        player.xx_seekToTime(totalTime * Double(value)) { [weak self] _ in
            self?.isSeeking = false
        }
    }

    func sliderView(_ sliderView: XXSliderView, valueChanged value: Float) {}
    func sliderView(_ sliderView: XXSliderView, tapped value: Float) {}

    // MARK: - Private

    private func showSmallSlider() {
        var frame = sliderView.sliderBtn.frame
        frame.size = CGSize(width: 6, height: 6)
        sliderView.sliderBtn.frame = frame
        sliderView.sliderBtn.layer.cornerRadius = 3
        currentLabel.isHidden = true
        totalLabel.isHidden = true
    }

    private func showLargeSlider() {
        var frame = sliderView.sliderBtn.frame
        frame.size = CGSize(width: 20, height: 20)
        sliderView.sliderBtn.frame = frame
        sliderView.sliderBtn.layer.cornerRadius = 10
        currentLabel.isHidden = false
        totalLabel.isHidden = false
    }

    private func convertTimeSecond(_ timeSecond: Int) -> String {
        let second = timeSecond
        if timeSecond < 60 {
            return String(format: "00:%02d", second)
        } else if timeSecond < 3600 {
            return String(format: "%02d:%02d", second / 60, second % 60)
        } else {
            return String(format: "%02d:%02d:%02d", second / 3600, second % 3600 / 60, second % 60)
        }
    }
}
