//
//  XXDefaultCoverView.swift
//  XXPhotoBrowser
//
//  Swift 版本 - 默认遮罩视图
//

import Foundation
import UIKit

open class XXDefaultCoverView: NSObject, XXCoverViewProtocol {

    public weak var browser: XXPhotoBrowser?

    /// 遮罩控件所在的容器，用于读取真实的 safeAreaInsets（含横屏左右安全区）
    private weak var containerView: UIView?

    private enum Layout {
        static let horizontalMargin: CGFloat = 20
        static let verticalMargin: CGFloat = 30
        static let controlSpacing: CGFloat = 10
    }

    /// 数量Label
    public lazy var countLabel: UILabel = {
        let label = UILabel()
        label.textColor = .white
        label.font = UIFont.systemFont(ofSize: 16)
        label.textAlignment = .center
        label.bounds = CGRect(x: 0, y: 0, width: 80, height: 30)
        label.isHidden = true
        return label
    }()

    /// 页码
    public lazy var pageControl: UIPageControl = {
        let page = UIPageControl()
        page.hidesForSinglePage = true
        page.isHidden = true
        page.isEnabled = false
        if #available(iOS 14.0, *) {
            page.backgroundStyle = .minimal
        }
        return page
    }()

    /// 保存按钮
    public lazy var saveBtn: UIButton = {
        let btn = UIButton()
        btn.bounds = CGRect(x: 0, y: 0, width: 50, height: 30)
        btn.setTitle("保存", for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = UIFont.systemFont(ofSize: 15)
        btn.layer.cornerRadius = 5
        btn.layer.masksToBounds = true
        btn.layer.borderColor = UIColor.white.cgColor
        btn.layer.borderWidth = 1
        btn.isHidden = true
        btn.addTarget(self, action: #selector(saveBtnClick(_:)), for: .touchUpInside)
        return btn
    }()

    public override init() { super.init() }

    // MARK: - XXCoverViewProtocol

    public func addCover(to view: UIView?) {
        guard let view else { return }
        containerView = view
        view.addSubview(countLabel)
        view.addSubview(pageControl)
        view.addSubview(saveBtn)
        let count = browser?.photos.count ?? 0
        pageControl.numberOfPages = count
        let size = pageControl.size(forNumberOfPages: count)
        pageControl.bounds = CGRect(x: 0, y: 0, width: size.width, height: size.height)
    }

    /// 容器坐标系中的安全区。容器已上屏时优先使用 UIKit 提供的真实 inset，
    /// 这样横屏刘海/灵动岛的左右 inset 与竖屏底部 home indicator 都能覆盖；
    /// 尚未上屏时退回设备级推断，避免首帧布局越界。
    private var safeAreaInsets: UIEdgeInsets {
        if let containerView, containerView.window != nil {
            return containerView.safeAreaInsets
        }
        if let insets = browser?.view.safeAreaInsets, insets != .zero {
            return insets
        }
        return UIEdgeInsets(top: XXSafeTopSpace(),
                            left: 0,
                            bottom: XXSafeBottomSpace(),
                            right: 0)
    }

    public func updateLayout(with frame: CGRect) {
        let width = frame.width
        let height = frame.height
        let insets = safeAreaInsets
        let safeWidth = max(0, width - insets.left - insets.right)

        // 页码指示器始终在安全区中居中；保存按钮显示时只压缩指示器宽度，不移动中心。
        let showsSaveButton = browser?.configure.hidesSavedBtn == false
        let reservedWidth = showsSaveButton
            ? saveBtn.bounds.width + Layout.controlSpacing
            : 0
        let centerX = insets.left + safeWidth * 0.5

        let countLabelHeight = countLabel.bounds.height
        countLabel.center = CGPoint(
            x: centerX,
            y: max(30, insets.top + 10 + countLabelHeight * 0.5)
        )

        let count = browser?.photos.count ?? 0
        let naturalPageSize = pageControl.size(forNumberOfPages: count)
        let maxPageWidth = max(0, safeWidth - Layout.horizontalMargin * 2 - reservedWidth)
        pageControl.bounds = CGRect(
            x: 0, y: 0,
            width: min(naturalPageSize.width, maxPageWidth),
            height: 30//naturalPageSize.height
        )
        // 两个控件的底边对齐，并且都位于安全区底部上方 verticalMargin 处
        let bottomY = height - insets.bottom - Layout.verticalMargin
        pageControl.center = CGPoint(
            x: centerX,
            y: bottomY - 15//naturalPageSize.height * 0.5
        )
        saveBtn.center = CGPoint(
            x: width - insets.right - Layout.horizontalMargin - saveBtn.bounds.width * 0.5,
            y: bottomY - saveBtn.bounds.height * 0.5
        )
    }

    public func updateCover(withCount count: Int, index: Int) {
        countLabel.text = String(format: "%d/%d", index + 1, count)
        pageControl.currentPage = index
    }

    public func updateCover(with photo: XXPhoto?) {
        guard let browser else { return }
        if photo?.isVideo == true {
            countLabel.isHidden = true
            pageControl.isHidden = true
            saveBtn.isHidden = true
        } else {
            if browser.configure.hidesCountLabel {
                countLabel.isHidden = true
            } else {
                countLabel.isHidden = browser.photos.count <= 1
            }
            if browser.configure.hidesPageControl {
                pageControl.isHidden = true
            } else if pageControl.hidesForSinglePage {
                pageControl.isHidden = browser.photos.count <= 1
            }
            saveBtn.isHidden = browser.configure.hidesSavedBtn
        }
    }

    @objc private func saveBtnClick(_ btn: UIButton) {
        guard let browser else { return }
        if let image = browser.curPhotoView?.imageView.image {
            browser.delegate?.photoBrowser(browser, onSaveBtnClick: browser.currentIndex, image: image)
        }
    }
}
