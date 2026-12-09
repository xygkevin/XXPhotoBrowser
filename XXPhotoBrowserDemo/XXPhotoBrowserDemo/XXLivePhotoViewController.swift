//
//  XXLivePhotoViewController.swift
//  XXPhotoBrowserDemo
//

import UIKit
import Photos
import PhotosUI
import XXPhotoBrowser

final class XXLivePhotoViewController: UIViewController {

    private let pickButton = UIButton(type: .system)
    private let tipLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "LivePhoto"
        view.backgroundColor = .systemBackground

        pickButton.setTitle("从相册选择 LivePhoto", for: .normal)
        pickButton.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        pickButton.addTarget(self, action: #selector(pickLivePhoto), for: .touchUpInside)

        tipLabel.text = "选择相册中的 LivePhoto 后，将直接进入图片浏览器。\n长按可播放 LivePhoto。"
        tipLabel.numberOfLines = 0
        tipLabel.textAlignment = .center
        tipLabel.textColor = .secondaryLabel

        let stack = UIStackView(arrangedSubviews: [pickButton, tipLabel])
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
        ])
    }

    @objc private func pickLivePhoto() {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .livePhotos
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }

    private func openBrowser(with asset: PHAsset) {
        let photo = XXPhoto()
        photo.imageAsset = asset
        photo.videoAsset = asset
        let configure = XXDemoSupport.makeConfigure()
        configure.isShowLivePhotoMark = true
        configure.isLivePhotoLongPressPlay = true
        let browser = XXPhotoBrowser(photos: [photo], currentIndex: 0)
        browser.configure = configure
        browser.show(from: self)
    }
}

extension XXLivePhotoViewController: PHPickerViewControllerDelegate {

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let identifier = results.first?.assetIdentifier else { return }
        let assets = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil)
        guard let asset = assets.firstObject else { return }
        openBrowser(with: asset)
    }
}
