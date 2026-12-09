//
//  XXImageFactory.swift
//  XXPhotoBrowserDemo
//
//  运行时生成占位图，避免 Demo 依赖二进制图片资源。
//

import UIKit

enum XXImageFactory {

    static let palette: [UIColor] = [
        UIColor(red: 0.96, green: 0.42, blue: 0.36, alpha: 1),
        UIColor(red: 0.25, green: 0.62, blue: 0.92, alpha: 1),
        UIColor(red: 0.35, green: 0.76, blue: 0.55, alpha: 1),
        UIColor(red: 0.98, green: 0.72, blue: 0.28, alpha: 1),
        UIColor(red: 0.62, green: 0.44, blue: 0.86, alpha: 1),
        UIColor(red: 0.18, green: 0.72, blue: 0.78, alpha: 1)
    ]

    static func image(index: Int, size: CGSize = CGSize(width: 600, height: 800)) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let top = palette[index % palette.count]
            let bottom = palette[(index + 2) % palette.count]
            let colors = [top.cgColor, bottom.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: colors,
                                         locations: [0, 1]) {
                context.cgContext.drawLinearGradient(
                    gradient,
                    start: .zero,
                    end: CGPoint(x: size.width, y: size.height),
                    options: []
                )
            }
            let title = "本地图片 \(index + 1)"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 42),
                .foregroundColor: UIColor.white
            ]
            let text = NSAttributedString(string: title, attributes: attributes)
            let textSize = text.size()
            text.draw(at: CGPoint(x: (size.width - textSize.width) / 2,
                                  y: (size.height - textSize.height) / 2))
        }
    }

    static func thumbnail(index: Int, size: CGSize) -> UIImage {
        image(index: index, size: CGSize(width: size.width * 3, height: size.height * 3))
    }
}
