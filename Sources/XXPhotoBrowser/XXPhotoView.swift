//
//  XXPhotoView.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 图片视图主体（图片/视频/LivePhoto 逻辑在 extension）
//

import Foundation
import UIKit
import PhotosUI

/// 自定义ScrollView：处理滑动到顶/底时禁止pan手势
internal final class XXScrollView: UIScrollView {

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer == panGestureRecognizer,
           gestureRecognizer.state == .possible,
           isScrollViewOnTopOrBottom() {
            return false
        }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }

    private func isScrollViewOnTopOrBottom() -> Bool {
        let translation = panGestureRecognizer.translation(in: self)
        if translation.y > 0 && contentOffset.y <= 0 { return true }
        let maxOffsetY = floor(contentSize.height - bounds.height)
        if translation.y < 0 && contentOffset.y >= maxOffsetY { return true }
        return false
    }
}

/// LivePhoto 标识视图
internal final class XXLivePhotoMarkView: UIView {
    private lazy var liveImgView: UIImageView = {
        let imgView = UIImageView()
        imgView.image = XXPhotoBrowserImage("xx_photo_live")
        imgView.tintColor = UIColor(red: 51/255, green: 51/255, blue: 51/255, alpha: 1)
        imgView.sizeToFit()
        return imgView
    }()
    private lazy var liveLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14)
        label.textColor = UIColor(red: 51/255, green: 51/255, blue: 51/255, alpha: 1)
        label.text = "LIVE"
        label.sizeToFit()
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(liveImgView)
        addSubview(liveLabel)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        var frame = liveImgView.frame
        frame.origin.x = 5
        frame.origin.y = (bounds.height - frame.height) / 2
        liveImgView.frame = frame
        frame = liveLabel.frame
        frame.origin.x = liveImgView.frame.maxX + 5
        frame.origin.y = (bounds.height - frame.height) / 2
        liveLabel.frame = frame
    }
}

open class XXPhotoView: UIView, UIScrollViewDelegate {

    internal lazy var scrollView: XXScrollView = {
        let sv = XXScrollView()
        sv.backgroundColor = .clear
        sv.delegate = self
        sv.clipsToBounds = false
        sv.isMultipleTouchEnabled = true
        sv.showsVerticalScrollIndicator = false
        sv.showsHorizontalScrollIndicator = false
        if #available(iOS 11.0, *) {
            sv.contentInsetAdjustmentBehavior = .never
        }
        return sv
    }()

    internal lazy var imageView: UIImageView = {
        let imgView: UIImageView
        if let imager = configure.imager {
            imgView = imager.imageViewClass().init()
        } else {
            imgView = UIImageView()
        }
        imgView.frame = scrollView.bounds
        return imgView
    }()

    internal lazy var playBtn: UIButton = {
        let btn = UIButton()
        btn.setImage(configure.videoPlayImage ?? XXPhotoBrowserImage("xx_video_play"), for: .normal)
        btn.addTarget(self, action: #selector(playAction), for: .touchUpInside)
        btn.isHidden = true
        btn.sizeToFit()
        btn.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        return btn
    }()

    internal lazy var loadingView: XXLoadingView = {
        let view = XXLoadingView.loadingView(withFrame: bounds,
                                             style: XXLoadingStyle(rawValue: configure.loadStyle.rawValue)!)
        view.failStyle = configure.failStyle
        view.lineWidth = 3
        view.radius = 12
        view.bgColor = .black
        view.strokeColor = .white
        return view
    }()

    internal lazy var videoLoadingView: XXLoadingView = {
        let view = XXLoadingView.loadingView(withFrame: bounds,
                                             style: XXLoadingStyle(rawValue: configure.videoLoadStyle.rawValue)!)
        view.failStyle = configure.videoFailStyle
        view.lineWidth = 3
        view.radius = 12
        view.bgColor = .black
        view.strokeColor = .white
        return view
    }()

    internal lazy var liveLoadingView: XXLoadingView = {
        let view = XXLoadingView.loadingView(withFrame: bounds,
                                             style: XXLoadingStyle(rawValue: configure.liveLoadStyle.rawValue)!)
        view.radius = 30
        view.lineWidth = 1
        view.bgColor = .white
        view.strokeColor = .white
        return view
    }()

    internal lazy var liveMarkView: XXLivePhotoMarkView = {
        let view = XXLivePhotoMarkView()
        view.backgroundColor = UIColor.white.withAlphaComponent(0.5)
        view.isHidden = true
        view.layer.cornerRadius = 2
        view.layer.masksToBounds = true
        return view
    }()

    internal private(set) var photo: XXPhoto?
    public var configure: XXPhotoBrowserConfigure
    internal weak var imager: (any XXWebImageProtocol)?
    internal weak var player: (any XXVideoPlayerProtocol)?
    internal weak var livePhoto: (any XXLivePhotoProtocol)?
    public weak var delegate: XXPhotoViewDelegate?

    public var imageSize: CGSize = .zero
    /// 双击放大倍数
    public var doubleZoomScale: CGFloat = 0
    public var realZoomScale: CGFloat = 0
    /// 拖拽消失前是否在播放（video extension 用关联对象语义）
    internal var isPlayingWhenPan = false

    public init(frame: CGRect, configure: XXPhotoBrowserConfigure) {
        self.configure = configure
        super.init(frame: frame)
        self.imager = configure.imager
        self.player = configure.player
        self.livePhoto = configure.livePhoto
        backgroundColor = .clear
        addSubview(scrollView)
        scrollView.addSubview(imageView)
    }
    required public init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit { cancelImageLoad() }

    // MARK: - 复用

    public func prepareForReuse() {
        imageSize = .zero
        loadingView.stopLoading()
        loadingView.removeFromSuperview()
        playBtn.removeFromSuperview()
        videoLoadingView.stopLoading()
        videoLoadingView.removeFromSuperview()
        liveLoadingView.stopLoading()
        liveLoadingView.removeFromSuperview()
        cancelImageLoad()
        imager?.photo = photo
        if configure.isClearMemoryWhenViewReuse { imager?.clearMemory(for: photo?.url) }
        imageView.removeFromSuperview()
        imageView = UIImageView()
        liveMarkView.removeFromSuperview()
    }

    public func resetImageView() {
        imageView.removeFromSuperview()
        let newView: UIImageView
        if let imager = configure.imager {
            newView = imager.imageViewClass().init()
        } else {
            newView = UIImageView()
        }
        imageView = newView
        scrollView.addSubview(imageView)
    }

    public func setupPhoto(_ photo: XXPhoto?) {
        self.photo = photo
        loadImage(with: photo, isOrigin: false)
    }

    public func setScrollMaxZoomScale(_ scale: CGFloat) {
        if scrollView.maximumZoomScale != scale { scrollView.maximumZoomScale = scale }
    }

    // MARK: - Loading 分发

    public func showLoading() {
        if photo?.isLivePhoto == true { showLiveLoading() }
        else if photo?.isVideo == true { showVideoLoading() }
    }
    public func hideLoading() {
        if photo?.isLivePhoto == true { hideLiveLoading() }
        else { hideVideoLoading() }
    }
    public func showFailure(_ error: Error) {
        if photo?.isLivePhoto == true { showLiveFailure(error) }
        else if photo?.isVideo == true { showVideoFailure(error) }
    }
    public func showPlayBtn() { showVideoPlayBtn() }

    // MARK: - 滑动/消失分发

    public func didScrollAppear() {
        if photo?.isLivePhoto == true { liveDidScrollAppear() }
        else if photo?.isVideo == true { videoDidScrollAppear() }
    }
    public func willScrollDisappear() {
        if photo?.isLivePhoto == true { liveWillScrollDisappear() }
        else if photo?.isVideo == true { videoWillScrollDisappear() }
    }
    public func didScrollDisappear() {
        if photo?.isLivePhoto == true { liveDidScrollDisappear() }
        else if photo?.isVideo == true { videoDidScrollDisappear() }
    }
    public func didDismissAppear() {
        if photo?.isLivePhoto == true { liveDidDismissAppear() }
        else if photo?.isVideo == true { videoDidDismissAppear() }
    }
    public func willDismissDisappear() {
        if photo?.isLivePhoto == true { liveWillDismissDisappear() }
        else if photo?.isVideo == true { videoWillDismissDisappear() }
    }
    public func didDismissDisappear() {
        if photo?.isLivePhoto == true { liveDidDismissDisappear() }
        else if photo?.isVideo == true { videoDidDismissDisappear() }
    }
    public func updateFrame() {
        if photo?.isLivePhoto == true { liveUpdateFrame() }
        else if photo?.isVideo == true { videoUpdateFrame() }
    }

    @objc public func playAction() { videoPlay() }
    public func pauseAction() { videoPause() }

    // MARK: - 布局

    public func resetFrame() {
        var width = bounds.width
        var height = bounds.height
        let isLandscape = width > height
        if configure.isAdaptiveSafeArea {
            let insets = UIDevice.xx_safeAreaInsets()
            if isLandscape {
                if configure.isFollowSystemRotation {
                    width -= (insets.left + insets.right)
                } else {
                    width -= (insets.top + insets.bottom)
                }
            } else {
                height -= (insets.top + insets.bottom)
            }
        }
        scrollView.bounds = CGRect(x: 0, y: 0, width: width, height: height)
        scrollView.center = CGPoint(x: bounds.width * 0.5, y: bounds.height * 0.5)
        loadingView.frame = bounds
        videoLoadingView.frame = bounds
        liveLoadingView.frame = bounds
        if photo != nil { adjustFrame() }
    }

    public func adjustFrame() { adjustImageFrame() }

    private func centerOfScrollViewContent(_ scrollView: UIScrollView) -> CGPoint {
        let offsetX = scrollView.bounds.width > scrollView.contentSize.width
            ? (scrollView.bounds.width - scrollView.contentSize.width) * 0.5 : 0
        let offsetY = scrollView.bounds.height > scrollView.contentSize.height
            ? (scrollView.bounds.height - scrollView.contentSize.height) * 0.5 : 0
        return CGPoint(x: scrollView.contentSize.width * 0.5 + offsetX,
                       y: scrollView.contentSize.height * 0.5 + offsetY)
    }

    public func zoom(to rect: CGRect, animated: Bool) {
        scrollView.zoom(to: rect, animated: animated)
    }

    // MARK: - UIScrollViewDelegate

    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        if photo?.isZooming == true && scrollView.zoomScale != 1.0 &&
            (scrollView.isDragging || scrollView.isDecelerating) {
            var offset = scrollView.contentOffset
            if offset.x < 0 { offset.x = 0 }
            photo?.zoomOffset = offset
        }
        if scrollView.zoomScale == 1.0 { photo?.offset = scrollView.contentOffset }
    }

    public func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

    public func scrollViewDidZoom(_ scrollView: UIScrollView) {
        imageView.center = centerOfScrollViewContent(scrollView)
    }

    public func scrollViewDidEndZooming(_ scrollView: UIScrollView,
                                        with view: UIView?, atScale scale: CGFloat) {
        photo?.zoomScale = scale
        photo?.isZooming = scale != 1
        zoomEnded(withScale: scale)
        setScrollMaxZoomScale(realZoomScale)
    }

    private func zoomEnded(withScale scale: CGFloat) {
        delegate?.photoView(self, zoomEndedWithScale: scale)
    }

    internal func loadFailed(error: Error) {
        delegate?.photoView(self, loadFailedWithError: error)
    }
}
