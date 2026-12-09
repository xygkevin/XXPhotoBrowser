//
//  XXVideoViewController.swift
//  XXPhotoBrowserDemo
//

import UIKit
import XXPhotoBrowser

final class XXVideoViewController: UITableViewController {

    private let urls = XXDemoSupport.videoURLs

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "视频播放"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        urls.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = "视频 \(indexPath.row + 1)"
        config.secondaryText = urls[indexPath.row].lastPathComponent
        cell.contentConfiguration = config
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let photos = urls.map { url -> XXPhoto in
            let photo = XXPhoto()
            photo.videoUrl = url
            photo.image = XXImageFactory.image(index: 0, size: CGSize(width: 1280, height: 720))
            photo.autoPlay = true
            return photo
        }
        let configure = XXDemoSupport.makeConfigure()
        configure.isVideoMutedPlay = false
        let browser = XXPhotoBrowser(photos: photos, currentIndex: indexPath.row)
        browser.configure = configure
        browser.show(from: self)
    }
}
