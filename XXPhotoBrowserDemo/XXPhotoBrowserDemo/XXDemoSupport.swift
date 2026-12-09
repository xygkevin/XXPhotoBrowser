//
//  XXDemoSupport.swift
//  XXPhotoBrowserDemo
//

import Foundation
import XXPhotoBrowser
import XXPhotoBrowserKingfisher
import XXPhotoBrowserAlamofire

enum XXDemoSupport {

    /// 构造一份启用全部可选适配层的配置。
    /// Kingfisher 8 的 UI API 要求主线程，因此这里标注 @MainActor。
    @MainActor
    static func makeConfigure() -> XXPhotoBrowserConfigure {
        let configure = XXPhotoBrowserConfigure.default()
        // 默认的 .zoom 只响应单击缩放关闭；下滑关闭需显式设为 .zoomScale（缩小消失）或 .zoomSlide（平移消失）
        configure.hideStyle = .zoomScale
        configure.isClearMemoryWhenDisappear = true
        configure.hidesSavedBtn = false
        configure.hidesCountLabel = false
        _ = configure.useKingfisherImager()
        _ = configure.useAlamofireLivePhoto()
        return configure
    }

    static let networkImageURLs: [URL] = [
        "https://picsum.photos/id/1015/1200/1600",
        "https://picsum.photos/id/1016/1600/1200",
        "https://picsum.photos/id/1018/1200/1600",
        "https://picsum.photos/id/1020/1600/1200",
        "https://picsum.photos/id/1024/1200/1600",
        "https://picsum.photos/id/1035/1600/1200"
    ].compactMap(URL.init(string:))

    static let videoURLs: [URL] = [
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4",
        "https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4"
    ].compactMap(URL.init(string:))
}
