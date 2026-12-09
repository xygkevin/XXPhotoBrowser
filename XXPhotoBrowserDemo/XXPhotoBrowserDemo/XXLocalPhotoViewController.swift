//
//  XXLocalPhotoViewController.swift
//  XXPhotoBrowserDemo
//

import UIKit
import XXPhotoBrowser

final class XXLocalPhotoViewController: UICollectionViewController {

    private let images = (0..<12).map { XXImageFactory.image(index: $0) }

    init() {
        let layout = UICollectionViewFlowLayout()
        let spacing: CGFloat = 2
        let column: CGFloat = 3
        let itemSize = (UIScreen.main.bounds.width - spacing * (column - 1)) / column
        layout.itemSize = CGSize(width: itemSize, height: itemSize * 1.3)
        layout.minimumLineSpacing = spacing
        layout.minimumInteritemSpacing = spacing
        super.init(collectionViewLayout: layout)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "本地图片"
        collectionView.register(XXPhotoCell.self, forCellWithReuseIdentifier: "cell")
        collectionView.backgroundColor = .systemBackground
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 numberOfItemsInSection section: Int) -> Int {
        images.count
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath) as! XXPhotoCell
        cell.imageView.image = images[indexPath.item]
        return cell
    }

    override func collectionView(_ collectionView: UICollectionView,
                                 didSelectItemAt indexPath: IndexPath) {
        let photos = images.enumerated().map { _, image -> XXPhoto in
            let photo = XXPhoto()
            photo.image = image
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
