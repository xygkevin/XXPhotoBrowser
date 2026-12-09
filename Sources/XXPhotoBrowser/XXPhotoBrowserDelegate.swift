//
//  XXPhotoBrowserDelegate.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 浏览器代理（全部为 optional，用 extension 默认实现）
//

import Foundation
import UIKit

public protocol XXPhotoBrowserDelegate: AnyObject {
    /// 滚动到一半时索引改变
    func photoBrowser(_ browser: XXPhotoBrowser, didChangedIndex index: Int)
    /// 选择photoView时回调
    func photoBrowser(_ browser: XXPhotoBrowser, didSelectAtIndex index: Int)
    /// 单击事件
    func photoBrowser(_ browser: XXPhotoBrowser, singleTapWithIndex index: Int)
    /// 双击事件
    func photoBrowser(_ browser: XXPhotoBrowser, doubleTapWithIndex index: Int)
    /// 长按事件
    func photoBrowser(_ browser: XXPhotoBrowser, longPressWithIndex index: Int)
    /// 旋转事件
    func photoBrowser(_ browser: XXPhotoBrowser, onDeciceChangedWithIndex index: Int, isLandscape: Bool)
    /// 缩放事件
    func photoBrowser(_ browser: XXPhotoBrowser, zoomEndedWithIndex index: Int, zoomScale scale: CGFloat)
    /// photoView复用回调
    func photoBrowser(_ browser: XXPhotoBrowser, reuseAtIndex index: Int, photoView: XXPhotoView)
    /// 保存按钮点击事件
    func photoBrowser(_ browser: XXPhotoBrowser, onSaveBtnClick index: Int, image: UIImage)
    /// 上下滑动消失 - 开始滑动时
    func photoBrowser(_ browser: XXPhotoBrowser, panBeginWithIndex index: Int)
    /// 滑动消失进度更新
    func photoBrowser(_ browser: XXPhotoBrowser, panChangeWithIndex index: Int, progress: CGFloat)
    /// 结束滑动时
    func photoBrowser(_ browser: XXPhotoBrowser, panEndedWithIndex index: Int, willDisappear disappear: Bool)
    /// 布局子视图
    func photoBrowser(_ browser: XXPhotoBrowser, willLayoutSubViews index: Int)
    /// browser完全消失回调
    func photoBrowser(_ browser: XXPhotoBrowser, didDisappearAtIndex index: Int)
    /// browser自定义加载方式时回调
    func photoBrowser(_ browser: XXPhotoBrowser, loadImageAtIndex index: Int, progress: Float, isOriginImage: Bool)
    /// browser加载失败自定义弹窗
    func photoBrowser(_ browser: XXPhotoBrowser, loadFailedAtIndex index: Int, error: Error)
    /// 自定义单个图片或视频的加载失败文字，优先级高于failureText
    func photoBrowser(_ browser: XXPhotoBrowser, failedTextAtIndex index: Int) -> String?
    /// 自定义单个图片或视频的加载失败图片，优先级高于failureImage
    func photoBrowser(_ browser: XXPhotoBrowser, failedImageAtIndex index: Int) -> UIImage?
    /// 视频播放状态回调
    func photoBrowser(_ browser: XXPhotoBrowser, videoStateChangeWith photoView: XXPhotoView, status: XXVideoPlayerStatus)
    /// 视频播放进度回调
    func photoBrowser(_ browser: XXPhotoBrowser, videoTimeChangeWith photoView: XXPhotoView, currentTime: TimeInterval, totalTime: TimeInterval)
    /// 视频加载回调，用于自定义加载方式
    func photoBrowser(_ browser: XXPhotoBrowser, videoLoadStart isStart: Bool, success: Bool)
    /// 可以在这里调用brower的相关视图
    func photoBrowserViewDidLoad(_ browser: XXPhotoBrowser)
    /// browser UIScrollViewDelegate
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewWillBeginDragging scrollView: UIScrollView)
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewDidScroll scrollView: UIScrollView)
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewDidEndDecelerating scrollView: UIScrollView)
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewDidEndDragging scrollView: UIScrollView, willDecelerate decelerate: Bool)
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewDidEndScrollingAnimation scrollView: UIScrollView)
}

public extension XXPhotoBrowserDelegate {
    func photoBrowser(_ browser: XXPhotoBrowser, didChangedIndex index: Int) {}
    func photoBrowser(_ browser: XXPhotoBrowser, didSelectAtIndex index: Int) {}
    func photoBrowser(_ browser: XXPhotoBrowser, singleTapWithIndex index: Int) {}
    func photoBrowser(_ browser: XXPhotoBrowser, doubleTapWithIndex index: Int) {}
    func photoBrowser(_ browser: XXPhotoBrowser, longPressWithIndex index: Int) {}
    func photoBrowser(_ browser: XXPhotoBrowser, onDeciceChangedWithIndex index: Int, isLandscape: Bool) {}
    func photoBrowser(_ browser: XXPhotoBrowser, zoomEndedWithIndex index: Int, zoomScale scale: CGFloat) {}
    func photoBrowser(_ browser: XXPhotoBrowser, reuseAtIndex index: Int, photoView: XXPhotoView) {}
    func photoBrowser(_ browser: XXPhotoBrowser, onSaveBtnClick index: Int, image: UIImage) {}
    func photoBrowser(_ browser: XXPhotoBrowser, panBeginWithIndex index: Int) {}
    func photoBrowser(_ browser: XXPhotoBrowser, panChangeWithIndex index: Int, progress: CGFloat) {}
    func photoBrowser(_ browser: XXPhotoBrowser, panEndedWithIndex index: Int, willDisappear disappear: Bool) {}
    func photoBrowser(_ browser: XXPhotoBrowser, willLayoutSubViews index: Int) {}
    func photoBrowser(_ browser: XXPhotoBrowser, didDisappearAtIndex index: Int) {}
    func photoBrowser(_ browser: XXPhotoBrowser, loadImageAtIndex index: Int, progress: Float, isOriginImage: Bool) {}
    func photoBrowser(_ browser: XXPhotoBrowser, loadFailedAtIndex index: Int, error: Error) {}
    func photoBrowser(_ browser: XXPhotoBrowser, failedTextAtIndex index: Int) -> String? { nil }
    func photoBrowser(_ browser: XXPhotoBrowser, failedImageAtIndex index: Int) -> UIImage? { nil }
    func photoBrowser(_ browser: XXPhotoBrowser, videoStateChangeWith photoView: XXPhotoView, status: XXVideoPlayerStatus) {}
    func photoBrowser(_ browser: XXPhotoBrowser, videoTimeChangeWith photoView: XXPhotoView, currentTime: TimeInterval, totalTime: TimeInterval) {}
    func photoBrowser(_ browser: XXPhotoBrowser, videoLoadStart isStart: Bool, success: Bool) {}
    func photoBrowserViewDidLoad(_ browser: XXPhotoBrowser) {}
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewWillBeginDragging scrollView: UIScrollView) {}
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewDidScroll scrollView: UIScrollView) {}
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewDidEndDecelerating scrollView: UIScrollView) {}
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewDidEndDragging scrollView: UIScrollView, willDecelerate decelerate: Bool) {}
    func photoBrowser(_ browser: XXPhotoBrowser, scrollViewDidEndScrollingAnimation scrollView: UIScrollView) {}
}
