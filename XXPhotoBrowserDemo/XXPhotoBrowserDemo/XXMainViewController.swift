//
//  XXMainViewController.swift
//  XXPhotoBrowserDemo
//

import UIKit

final class XXMainViewController: UITableViewController {

    private enum Row: Int, CaseIterable {
        case localImages
        case networkImages
        case videos
        case livePhotos

        var title: String {
            switch self {
            case .localImages:   return "本地图片（转场动画）"
            case .networkImages: return "网络图片（Kingfisher）"
            case .videos:        return "视频播放"
            case .livePhotos:    return "LivePhoto（相册选择）"
            }
        }

        var subtitle: String {
            switch self {
            case .localImages:   return "从 UIImageView 缩放打开，支持复用"
            case .networkImages: return "网络加载 + 原图切换 + 进度显示"
            case .videos:        return "系统 AVPlayer，自动播放与进度条"
            case .livePhotos:    return "从相册挑选 LivePhoto 并浏览"
            }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "XXPhotoBrowser Demo"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.rowHeight = 72
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        Row.allCases.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let row = Row(rawValue: indexPath.row)!
        var config = cell.defaultContentConfiguration()
        config.text = row.title
        config.secondaryText = row.subtitle
        config.secondaryTextProperties.color = .secondaryLabel
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let vc: UIViewController
        switch Row(rawValue: indexPath.row)! {
        case .localImages:   vc = XXLocalPhotoViewController()
        case .networkImages: vc = XXNetworkPhotoViewController()
        case .videos:        vc = XXVideoViewController()
        case .livePhotos:    vc = XXLivePhotoViewController()
        }
        navigationController?.pushViewController(vc, animated: true)
    }
}
