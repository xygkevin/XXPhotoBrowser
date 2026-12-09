//
//  XXNetworkPhotoViewController.swift
//  XXPhotoBrowserDemo
//

import UIKit
import XXPhotoBrowser

final class XXNetworkPhotoViewController: UICollectionViewController {

    private let urls = XXDemoSupport.networkImageURLs
    private var thumbnailTasks: [IndexPath: URLSessionDataTask] = [:]

    init() {
        let layout = UICollectionViewFlowLayout()
        let spacing: CGFloat = 2
        let itemSize = (UIScreen.main.bounds.width - spacing) / 2
        layout.itemSize = CGSize(width: itemSize, height: itemSize * 1.2)
        layout.minimumLineSpacing = spacing
        layout.minimumInteritemSpacing = spacing
        super.init(collectionViewLayout: layout)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "网络图片"
        collectionView.register(XXPhotoCell.self, forCellWithReuseIdentifier: "cell")
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 numberOfItemsInSection section: Int) -> Int {
        urls.count
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath) as! XXPhotoCell
        cell.imageView.image = XXImageFactory.image(index: indexPath.item)
        let url = urls[indexPath.item]
        let task = URLSession.shared.dataTask(with: url) { [weak collectionView] data, _, _ in
            guard let data, let image = UIImage(data: data) else { return }
            DispatchQueue.main.async {
                guard let cell = collectionView?.cellForItem(at: indexPath) as? XXPhotoCell else { return }
                cell.imageView.image = image
            }
        }
        thumbnailTasks[indexPath] = task
        task.resume()
        return cell
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 didEndDisplaying cell: UICollectionViewCell,
                                 forItemAt indexPath: IndexPath) {
        thumbnailTasks.removeValue(forKey: indexPath)?.cancel()
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 didSelectItemAt indexPath: IndexPath) {
        let photos = urls.map { url -> XXPhoto in
            let photo = XXPhoto()
            photo.url = url
            photo.originUrl = url
            photo.placeholderImage = XXImageFactory.image(index: 0)
            return photo
        }
        for case let cell as XXPhotoCell in collectionView.visibleCells {
            guard let item = collectionView.indexPath(for: cell)?.item else { continue }
            photos[item].sourceImageView = cell.imageView
            photos[item].sourceFrame = cell.imageView.convert(cell.imageView.bounds, to: view)
        }
        let browser = XXPhotoBrowser(photos: photos, currentIndex: indexPath.item)
        browser.configure = XXDemoSupport.makeConfigure()
        browser.show(from: self)
    }
}
