//
//  XXPhotoBrowserDefine.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 全局定义、枚举、Block 类型别名
//

import Foundation
import UIKit

// MARK: - Block 类型别名

/// 图片加载进度回调 (已接收大小, 总大小)
public typealias XXWebImageProgressBlock = (_ receivedSize: Int, _ expectedSize: Int) -> Void

/// 图片加载完成回调 (图片, URL, 是否完成, 错误)
public typealias XXWebImageCompletionBlock = (_ image: UIImage?, _ url: URL?, _ finished: Bool, _ error: Error?) -> Void

/// 相册资源获取图片回调 (数据, 图片, 错误)
public typealias XXPhotoImageCompletion = (_ data: Data?, _ image: UIImage?, _ error: Error?) -> Void

/// 相册资源获取视频回调 (URL, 错误)
public typealias XXPhotoVideoCompletion = (_ url: URL?, _ error: Error?) -> Void

// MARK: - 枚举

/// 图片浏览器的显示方式
public enum XXPhotoBrowserShowStyle: Int {
    case none = 0        /// 直接显示，默认方式
    case zoom            /// 缩放显示，动画效果
    case push            /// push方式展示
    case pushZoom        /// push与缩放操作结合，实际做的是push操作
}

/// 图片浏览器的隐藏方式
public enum XXPhotoBrowserHideStyle: Int {
    case none = 0        /// 无动画
    case zoom            /// 点击缩放消失
    case zoomScale       /// 点击缩放消失、滑动缩小后消失
    case zoomSlide       /// 点击缩放消失、滑动平移后消失
}

/// 图片浏览器的加载方式
public enum XXPhotoBrowserLoadStyle: Int {
    case indeterminate = 0       /// 不明确的加载方式
    case indeterminateMask       /// 不明确的加载方式带阴影
    case determinate             /// 明确的加载方式带进度条
    case determinateSector       /// 明确的加载方式扇形进度
    case custom                  /// 自定义加载方式
}

/// 图片加载失败的显示方式
public enum XXPhotoBrowserFailStyle: Int {
    case onlyText = 0    /// 显示文字
    case onlyImage      /// 显示图片
    case imageAndText   /// 显示图片+文字
    case custom         /// 自定义（如：显示HUD）
}

/// 视频播放器状态
public enum XXVideoPlayerStatus: Int {
    case prepared = 0   /// 准备中
    case buffering      /// 缓冲
    case playing        /// 播放
    case paused         /// 暂停
    case ended          /// 播放结束
    case failed         /// 播放失败
}

/// LivePhoto 播放状态
public enum XXLivePlayStatus: Int {
    case begin = 0
    case ended
}

/// 加载视图样式
public enum XXLoadingStyle: Int {
    case indeterminate = 0
    case indeterminateMask
    case determinate
    case determinateSector
    case custom
}

// MARK: - 错误

public enum XXPhotoBrowserError: LocalizedError {
    case noImageAsset
    case notImageAsset
    case notVideoAsset
    case noVideoAsset
    case imageLoadFailed
    case custom(String)

    public var errorDescription: String? {
        switch self {
        case .noImageAsset: return "没有图片资源"
        case .notImageAsset: return "不是图片资源"
        case .notVideoAsset: return "不是视频资源"
        case .noVideoAsset: return "没有视频资源"
        case .imageLoadFailed: return "图片加载失败"
        case .custom(let msg): return msg
        }
    }

    public var nsError: NSError {
        NSError(domain: "com.browser.error", code: -1,
                userInfo: [NSLocalizedDescriptionKey: errorDescription ?? ""])
    }
}
