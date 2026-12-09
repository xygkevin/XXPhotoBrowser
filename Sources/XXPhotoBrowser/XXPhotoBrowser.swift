//
//  XXPhotoBrowser.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 浏览器主体
//

import Foundation
import UIKit
import AVFoundation

open class XXPhotoBrowser: UIViewController {

    /// 底部内容视图
    public private(set) lazy var contentView: UIView = {
        let view = UIView(frame: self.view.bounds)
        view.center = self.view.center
        view.backgroundColor = .clear
        return view
    }()

    /// 滑动容器视图
    public private(set) lazy var photoScrollView: XXPanBackScrollView = {
        var frame = view.bounds
        frame.origin.x -= configure.photoViewPadding
        frame.size.width += 2 * configure.photoViewPadding
        let sv = XXPanBackScrollView(frame: frame)
        sv.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        sv.isPagingEnabled = true
        sv.delegate = self
        sv.showsVerticalScrollIndicator = false
        sv.showsHorizontalScrollIndicator = false
        sv.alwaysBounceHorizontal = true
        sv.backgroundColor = .clear
        sv.clipsToBounds = false
        if configure.isPush && configure.isPopGestureEnabled {
            sv.xx_gestureHandleEnabled = true
        }
        if #available(iOS 11.0, *) {
            sv.contentInsetAdjustmentBehavior = .never
        } else {
            automaticallyAdjustsScrollViewInsets = false
        }
        return sv
    }()

    /// 图片模型数组
    public private(set) var photos: [XXPhoto]
    /// 当前索引
    public private(set) var currentIndex: Int
    /// 当前显示的photoView
    public private(set) var curPhotoView: XXPhotoView?
    /// 当前模型
    public var curPhoto: XXPhoto? { currentPhoto() }
    /// 自定义遮罩视图数组
    public private(set) var coverViews: [UIView]?
    /// 视频进度视图
    public private(set) weak var progressView: UIView?

    /// 当前是否横屏
    public var isLandscape: Bool { rotationHandler.isLandscape }
    /// 当前设备方向
    public var currentOrientation: UIDeviceOrientation { rotationHandler.currentOrientation }

    public weak var delegate: XXPhotoBrowserDelegate?
    public var configure: XXPhotoBrowserConfigure {
        get { _configure }
        set { _configure = newValue }
    }
    private var _configure: XXPhotoBrowserConfigure = .default()

    // 内部
    internal var visiblePhotoViews = [XXPhotoView]()
    internal var reusablePhotoViews = Set<XXPhotoView>()
    internal var layoutBlock: ((XXPhotoBrowser, CGRect) -> Void)?
    private var isStatusBarShow = false
    private var statusBarStyle: UIStatusBarStyle = .lightContent

    internal let handler = XXPhotoBrowserHandler()
    internal let gestureHandler = XXPhotoGestureHandler()
    internal let rotationHandler = XXPhotoRotationHandler()

    private weak var cover: (any XXCoverViewProtocol)?
    private weak var imager: (any XXWebImageProtocol)?
    private weak var player: (any XXVideoPlayerProtocol)?
    private weak var progress: (any XXProgressViewProtocol)?
    private weak var livePhoto: (any XXLivePhotoProtocol)?

    // MARK: - 创建

    public class func photoBrowser(with photos: [XXPhoto], currentIndex index: Int) -> XXPhotoBrowser {
        XXPhotoBrowser(photos: photos, currentIndex: index)
    }

    public init(photos: [XXPhoto], currentIndex index: Int) {
        self.photos = photos
        self.currentIndex = index
        super.init(nibName: nil, bundle: nil)
        visiblePhotoViews = []
        reusablePhotoViews = []
    }
    required public init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        rotationHandler.removeDeviceOrientationObserver()
    }

    // MARK: - 生命周期

    open override func viewDidLoad() {
        super.viewDidLoad()
        initUI()
    }

    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)

        if handler.isAppeared { return }
        handler.isAppeared = true

        guard let photo = currentPhoto(), let photoView = currentPhotoView() else { return }
        curPhotoView = photoView

        if imager?.imageFromMemory(for: photo.url) != nil || photo.image != nil {
            photoView.setupPhoto(photo)
        } else {
            photoView.imageView.image = photo.placeholderImage ?? photo.sourceImageView?.image
            photoView.adjustFrame()
        }

        handler.browserShow()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.addGestureAndObserver()
        }
    }

    open override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        guard gestureHandler.isDismiss else { return }
        curPhotoView?.didDismissDisappear()
        delegate?.photoBrowser(self, didDisappearAtIndex: currentIndex)
        configure.didDisappear()
    }

    open override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        imager?.clearMemory()
    }

    open override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        if UIDevice.xx_isMac() {
            contentView.frame = view.bounds
            layoutSubviewsCore()
        }
    }

    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // viewDidLoad 阶段视图尚未入窗，safeAreaInsets 可能为 0；入窗后必须重算一次
        layoutCoverViews()
    }

    open override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        // 安全区变化（旋转、分屏、present 方式变化等）时同步刷新遮罩控件位置
        layoutCoverViews()
    }

    private func initValue() {
        visiblePhotoViews = []
        reusablePhotoViews = []
    }

    private func initUI() {
        view.addSubview(contentView)
        contentView.addSubview(photoScrollView)

        setupCoverViews()
        layoutSubviewsCore()

        delegate?.photoBrowserViewDidLoad(self)

        let frame = photoScrollView.bounds
        let contentSize = CGSize(width: frame.width * CGFloat(photos.count), height: frame.height)
        photoScrollView.contentSize = contentSize
        let offset = CGPoint(x: frame.width * CGFloat(currentIndex), y: 0)
        photoScrollView.setContentOffset(offset, animated: false)
        if photoScrollView.contentOffset.x == 0 {
            scrollViewDidScroll(photoScrollView)
        }
    }

    private func addGestureAndObserver() {
        gestureHandler.addGestureRecognizer()
        if configure.isFollowSystemRotation { return }
        if configure.isScreenRotateDisabled {
            rotationHandler.removeDeviceOrientationObserver()
        } else {
            rotationHandler.addDeviceOrientationObserver()
        }
    }

    // MARK: - Setter

    private func setIsStatusBarShow(_ show: Bool) {
        isStatusBarShow = show
        if handler.statusBarAppearance {
            setNeedsStatusBarAppearanceUpdate()
        }
    }

    private func setStatusBarStyle(_ style: UIStatusBarStyle) {
        statusBarStyle = style
        if handler.statusBarAppearance {
            setNeedsStatusBarAppearanceUpdate()
        }
    }

    // MARK: - 系统方法

    open override var shouldAutorotate: Bool { configure.isFollowSystemRotation }
    open override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        configure.isFollowSystemRotation ? .all : .portrait
    }
    open override var prefersStatusBarHidden: Bool { !isStatusBarShow }
    open override var preferredStatusBarStyle: UIStatusBarStyle { statusBarStyle }
    open override var prefersHomeIndicatorAutoHidden: Bool { true }

    // MARK: - Public

    /// 为浏览器添加自定义遮罩视图（弃用）
    public func setupCoverViews(_ views: [UIView], layoutBlock: ((XXPhotoBrowser, CGRect) -> Void)?) {
        coverViews = views
        self.layoutBlock = layoutBlock
    }

    public func show(from vc: UIViewController) {
        loadConfigure()
        handler.showFromVC(vc)
    }

    public func dismiss() {
        gestureHandler.browserDismiss()
    }

    public func selectedPhoto(withIndex index: Int, animated: Bool) {
        guard index >= 0 && index < photos.count else { return }
        guard currentIndex != index else { return }
        curPhotoView?.willScrollDisappear()
        handler.isAnimated = animated
        let offset = CGPoint(x: photoScrollView.frame.width * CGFloat(index), y: 0)
        photoScrollView.setContentOffset(offset, animated: animated)
        if !animated { updateCurrentPhotoView() }
    }

    public func removePhoto(at index: Int) {
        guard index >= 0 && index < photos.count else { return }
        if currentIndex == index { curPhotoView?.didDismissDisappear() }
        var list = photos
        list.remove(at: index)
        resetPhotoBrowser(with: list)
    }

    public func resetPhotoBrowser(with photos: [XXPhoto]) {
        if photos.isEmpty { dismiss(); return }
        self.photos = photos
        for view in visiblePhotoViews { view.removeFromSuperview() }
        for view in reusablePhotoViews { view.removeFromSuperview() }
        visiblePhotoViews.removeAll()
        reusablePhotoViews.removeAll()
        updateReusableViews()
        setupPhotoViews()
        updateViewIndex()
        layoutSubviewsCore()
        updateCurrentPhotoView()
    }

    public func resetPhotoBrowser(with photo: XXPhoto, index: Int) {
        guard index >= 0 && index < photos.count else { return }
        var list = photos
        list[index] = photo
        photos = list
        updateReusableViews()
        setupPhotoViews()
        updateViewIndex()
        layoutSubviewsCore()
        updateCurrentPhotoView()
    }

    /// 加载原图方法，外部调用
    public func loadCurrentPhotoImage() {
        curPhotoView?.loadOriginImage()
    }

    // MARK: - configure

    private func loadConfigure() {
        setupCoverProtocol(configure.cover)
        setupWebImageProtocol(configure.imager)
        setupVideoPlayerProtocol(configure.player)
        setupVideoProgressProtocol(configure.progress)
        setupLivePhotoProtocol(configure.livePhoto)
        handler.browser = self
        gestureHandler.browser = self
        rotationHandler.browser = self
        setIsStatusBarShow(configure.isStatusBarShow)
        setStatusBarStyle(configure.statusBarStyle)
    }

    private func setupCoverProtocol(_ protocol: (any XXCoverViewProtocol)?) {
        guard let `protocol` else { return }
        `protocol`.browser = self
        cover = `protocol`
    }

    private func setupWebImageProtocol(_ protocol: (any XXWebImageProtocol)?) {
        guard let `protocol` else { return }
        `protocol`.browser = self
        imager = `protocol`
    }

    private func setupVideoPlayerProtocol(_ protocol: (any XXVideoPlayerProtocol)?) {
        guard let `protocol` else { return }
        `protocol`.browser = self
        player = `protocol`

        `protocol`.playerStatusChange = { [weak self] mgr, status in
            guard let self, let player = self.player else { return }
            guard self.curPhotoView?.photo?.isVideo == true else { return }
            guard self.curPhoto?.videoUrl == mgr.assetURL else { return }
            switch status {
            case .prepared:
                try? AVAudioSession.sharedInstance().setCategory(.playback,
                                                                  options: .allowBluetoothHFP)
                try? AVAudioSession.sharedInstance().setActive(true)
                fallthrough
            case .buffering:
                self.curPhotoView?.showLoading()
            case .playing:
                self.curPhotoView?.hideLoading()
            case .ended:
                if self.configure.isVideoReplay {
                    player.xx_replay()
                } else {
                    player.xx_seekToTime(0) { [weak self] _ in self?.player?.xx_pause() }
                    self.curPhotoView?.showPlayBtn()
                }
            case .failed:
                self.curPhotoView?.showFailure(player.error ?? XXPhotoBrowserError.custom("视频播放失败").nsError)
                self.progressView?.isHidden = true
            case .paused:
                break
            }
            if let progress = self.progress {
                progress.photo = self.curPhotoView?.photo
                progress.updatePlayStatus(status)
            }
            if let photoView = self.visiblePhotoViews.first(where: { $0.photo?.videoUrl == mgr.assetURL }) {
                self.delegate?.photoBrowser(self, videoStateChangeWith: photoView, status: status)
            }
        }

        `protocol`.playerPlayTimeChange = { [weak self] mgr, current, total in
            guard let self, self.player != nil else { return }
            self.progress?.updateCurrentTime(current, totalTime: total)
            if let photoView = self.visiblePhotoViews.first(where: { $0.photo?.videoUrl == mgr.assetURL }) {
                self.delegate?.photoBrowser(self, videoTimeChangeWith: photoView,
                                            currentTime: current, totalTime: total)
            }
        }

        `protocol`.playerGetVideoSize = { [weak self] mgr, size in
            guard let self, self.player != nil else { return }
            if let photo = self.photos.first(where: { $0.videoUrl == mgr.assetURL }) {
                photo.videoSize = size
            }
            if self.curPhoto?.videoUrl == mgr.assetURL { self.curPhotoView?.adjustFrame() }
        }
    }

    private func setupLivePhotoProtocol(_ protocol: (any XXLivePhotoProtocol)?) {
        guard let `protocol` else { return }
        `protocol`.browser = self
        livePhoto = `protocol`
        `protocol`.liveStatusChanged = { [weak self] _, status in
            guard let self else { return }
            if self.gestureHandler.isPanBegan { return }
            if !self.configure.isShowLivePhotoMark { return }
            self.curPhotoView?.liveMarkView.isHidden = (status == .begin)
        }
    }

    private func setupVideoProgressProtocol(_ protocol: (any XXProgressViewProtocol)?) {
        guard let `protocol` else { return }
        `protocol`.browser = self
        progress = `protocol`
        progressView = `protocol`.progressView
        progressView?.isHidden = true
    }

    // MARK: - Private

    private func setupCoverViews() {
        cover?.addCover(to: contentView)
        if player != nil && progress != nil, let progressView {
            contentView.addSubview(progressView)
        }
        updateViewIndex()
        if let coverViews {
            for view in coverViews { contentView.addSubview(view) }
        }
    }

    private func updateCoverViews() {
        guard let photo = currentPhoto() else { return }
        if photo.isVideo {
            progressView?.isHidden = configure.isHideProgressView
        } else {
            progressView?.isHidden = true
        }
        if let cover {
            cover.photo = photo
            cover.updateCover(with: photo)
        }
    }

    private func photoViewDidSelected() {
        guard let photoView = currentPhotoView() else { return }
        curPhotoView = photoView
        photoView.didScrollAppear()
        updateCoverViews()
        delegate?.photoBrowser(self, didSelectAtIndex: currentIndex)
    }

    private func dequeueReusablePhotoView() -> XXPhotoView {
        let photoView: XXPhotoView
        if let reused = reusablePhotoViews.first {
            photoView = reused
            reusablePhotoViews.remove(reused)
        } else {
            photoView = XXPhotoView(frame: photoScrollView.bounds, configure: configure)
            photoView.scrollView.clipsToBounds = false
        }
        photoView.tag = -1
        return photoView
    }

    private func updateReusableViews() {
        var viewsToRemove = [XXPhotoView]()
        for photoView in visiblePhotoViews {
            let f = photoView.frame
            let offsetX = photoScrollView.contentOffset.x
            let w = photoScrollView.frame.width
            if f.origin.x + f.width < offsetX - w || f.origin.x > offsetX + 2 * w {
                photoView.prepareForReuse()
                photoView.removeFromSuperview()
                photoView.setupPhoto(nil)
                viewsToRemove.append(photoView)
                reusablePhotoViews.insert(photoView)
            }
        }
        for view in viewsToRemove {
            if let idx = visiblePhotoViews.firstIndex(of: view) { visiblePhotoViews.remove(at: idx) }
        }
    }

    private func setupPhotoViews() {
        let index = Int(photoScrollView.contentOffset.x / photoScrollView.frame.width + 0.5)
        for i in max(0, index - 1)...min(photos.count - 1, index + 1) {
            guard i >= 0 && i < photos.count else { continue }
            var photoView = photoView(for: i)
            if photoView == nil {
                photoView = dequeueReusablePhotoView()
                photoView?.delegate = self
                let frame = photoScrollView.bounds
                let padding = configure.photoViewPadding
                let w = frame.width - padding * 2
                let h = frame.height
                let x = padding + CGFloat(i) * (padding * 2 + w)
                photoView?.frame = CGRect(x: x, y: 0, width: w, height: h)
                photoView?.tag = i
                if let pv = photoView {
                    photoScrollView.addSubview(pv)
                    visiblePhotoViews.append(pv)
                    pv.resetFrame()
                }
            }
            guard let pv = photoView else { continue }
            if pv.photo == nil && handler.isShow && !gestureHandler.isClickDismiss {
                pv.setupPhoto(photos[i])
            }
            delegate?.photoBrowser(self, reuseAtIndex: i, photoView: pv)
        }

        if index != currentIndex && handler.isShow && index >= 0 && index < photos.count {
            currentIndex = index
            guard let photoView = currentPhotoView() else { return }
            curPhotoView = photoView
            if let photo = currentPhoto(), photo.failed { photoView.setupPhoto(photo) }
            if photoView.scrollView.zoomScale != 1.0 {
                gestureHandler.removePanGesture()
            } else {
                gestureHandler.addPanGesture(false)
            }
            updateViewIndex()
            delegate?.photoBrowser(self, didChangedIndex: currentIndex)
        }
    }

    private func photoView(for index: Int) -> XXPhotoView? {
        visiblePhotoViews.first { $0.tag == index }
    }

    private func updateCurrentPhotoView() {
        for photoView in visiblePhotoViews {
            if photoView !== curPhotoView {
                photoView.didScrollDisappear()
                photoView.scrollView.clipsToBounds = true
            }
            if photoView === curPhotoView && photoView.scrollView.zoomScale > 1 {
                photoView.scrollView.clipsToBounds = false
            }
        }
        photoViewDidSelected()

        if configure.isResumePhotoZoom {
            for (idx, photoView) in visiblePhotoViews.enumerated() {
                guard idx < photos.count else { break }
                photos[idx].isZooming = false
                photoView.scrollView.setZoomScale(1.0, animated: false)
            }
        }

        if currentPhotoView()?.scrollView.zoomScale ?? 0 > 1.0 {
            gestureHandler.removePanGesture()
        } else {
            gestureHandler.addPanGesture(false)
        }
    }

    private func updateViewIndex() {
        cover?.updateCover(withCount: photos.count, index: currentIndex)
    }

    private func currentPhoto() -> XXPhoto? {
        guard currentIndex >= 0 && currentIndex < photos.count else { return nil }
        return photos[currentIndex]
    }

    private func currentPhotoView() -> XXPhotoView? {
        photoView(for: currentIndex)
    }

    // MARK: - 布局

    internal func layoutSubviewsCore() {
        let padding = configure.photoViewPadding
        var frame = contentView.bounds
        frame.origin.x -= padding
        frame.size.width += padding * 2
        let photoScrollW = frame.width
        let photoScrollH = frame.height
        let pointX = photoScrollW * 0.5 - padding

        photoScrollView.frame = frame
        photoScrollView.center = CGPoint(x: pointX, y: photoScrollH * 0.5)

        let w = photoScrollW - padding * 2
        let h = photoScrollH
        for photoView in visiblePhotoViews {
            let x = padding + CGFloat(photoView.tag) * (padding * 2 + w)
            photoView.frame = CGRect(x: x, y: 0, width: w, height: h)
            photoView.resetFrame()
        }

        photoScrollView.contentOffset = CGPoint(x: CGFloat(currentIndex) * photoScrollW, y: 0)
        photoScrollView.contentSize = CGSize(width: photoScrollW * CGFloat(photos.count), height: 0)

        layoutCoverViews()
        delegate?.photoBrowser(self, willLayoutSubViews: currentIndex)
    }

    private func layoutCoverViews() {
        cover?.updateLayout(with: contentView.bounds)
        progress?.updateLayout(with: contentView.bounds)
        layoutBlock?(self, contentView.bounds)
    }

    internal func browserFirstAppear() {
        guard let photoView = curPhotoView, let photo = currentPhoto() else { return }
        photoView.setupPhoto(photo)
        photoViewDidSelected()
        rotationHandler.deviceOrientationDidChange()
    }

    internal func removeRotationObserver() {
        rotationHandler.removeDeviceOrientationObserver()
    }

    internal func setStatusBarShow(_ show: Bool) {
        setIsStatusBarShow(show)
    }
}

// MARK: - XXPhotoViewDelegate

extension XXPhotoBrowser: XXPhotoViewDelegate {
    public func photoView(_ photoView: XXPhotoView, zoomEndedWithScale scale: CGFloat) {
        guard let cur = curPhotoView, cur.tag == photoView.tag else { return }
        if scale == 1.0 { gestureHandler.addPanGesture(false) }
        else { gestureHandler.removePanGesture() }
        delegate?.photoBrowser(self, zoomEndedWithIndex: currentIndex, zoomScale: scale)
    }

    public func photoView(_ photoView: XXPhotoView, loadFailedWithError error: Error) {
        let index = photoView.tag
        delegate?.photoBrowser(self, loadFailedAtIndex: index, error: error)
        if photoView.photo?.isVideo == true {
            let failText = delegate?.photoBrowser(self, failedTextAtIndex: index)
                ?? configure.failureText ?? "视频播放失败"
            let failImage = delegate?.photoBrowser(self, failedImageAtIndex: index)
                ?? configure.failureImage ?? XXPhotoBrowserImage("loading_error")
            photoView.videoLoadingView.failText = failText
            photoView.videoLoadingView.failImage = failImage
        } else {
            let failText = delegate?.photoBrowser(self, failedTextAtIndex: index)
                ?? configure.failureText ?? "图片加载失败"
            let failImage = delegate?.photoBrowser(self, failedImageAtIndex: index)
                ?? configure.failureImage ?? XXPhotoBrowserImage("loading_error")
            photoView.loadingView.failText = failText
            photoView.loadingView.failImage = failImage
        }
    }

    public func photoView(_ photoView: XXPhotoView, loadProgress progress: Float, isOriginImage: Bool) {
        delegate?.photoBrowser(self, loadImageAtIndex: currentIndex, progress: progress,
                               isOriginImage: isOriginImage)
    }

    public func photoView(_ photoView: XXPhotoView, loadStart isStart: Bool, success: Bool) {
        delegate?.photoBrowser(self, videoLoadStart: isStart, success: success)
    }
}

// MARK: - XXPhotoGestureDelegate

extension XXPhotoBrowser: XXPhotoGestureDelegate {
    public func browserWillDisappear() {
        curPhotoView?.willDismissDisappear()
        if curPhoto?.isVideo == true { progressView?.isHidden = true }
    }
    public func browserCancelDisappear() {
        curPhotoView?.didDismissAppear()
        updateCoverViews()
    }
    public func browserDidDisappear() {
        if curPhoto?.isVideo == true { progressView?.isHidden = true }
    }
}

// MARK: - XXPhotoRotationDelegate

extension XXPhotoBrowser: XXPhotoRotationDelegate {
    public func willRotation(_ isLandscape: Bool) {
        if isLandscape { gestureHandler.removePanGesture() }
        else { gestureHandler.addPanGesture(false) }
    }
    public func didRotation(_ isLandscape: Bool) {
        if isLandscape {
            if isStatusBarShow {
                gestureHandler.isStatusBarShowing = isStatusBarShow
                setIsStatusBarShow(false)
            }
        } else {
            if gestureHandler.isStatusBarShowing {
                setIsStatusBarShow(true)
                gestureHandler.isStatusBarShowing = false
            }
        }
    }
}

// MARK: - UIScrollViewDelegate

extension XXPhotoBrowser: UIScrollViewDelegate {
    public func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        curPhotoView?.willScrollDisappear()
        delegate?.photoBrowser(self, scrollViewWillBeginDragging: scrollView)
    }

    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        if rotationHandler.isRotation || handler.isRecover { return }
        updateReusableViews()
        setupPhotoViews()
        delegate?.photoBrowser(self, scrollViewDidScroll: scrollView)
    }

    public func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        updateCurrentPhotoView()
        delegate?.photoBrowser(self, scrollViewDidEndDecelerating: scrollView)
    }

    public func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { updateCurrentPhotoView() }
        delegate?.photoBrowser(self, scrollViewDidEndDragging: scrollView, willDecelerate: decelerate)
    }

    public func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        if handler.isAnimated {
            handler.isAnimated = false
            updateCurrentPhotoView()
        }
        delegate?.photoBrowser(self, scrollViewDidEndScrollingAnimation: scrollView)
    }

    open override func viewWillTransition(to size: CGSize,
                                          with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        rotationHandler.handleSystemRotation(to: size)
    }
}
