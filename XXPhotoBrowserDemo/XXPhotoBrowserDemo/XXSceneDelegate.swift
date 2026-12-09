//
//  XXSceneDelegate.swift
//  XXPhotoBrowserDemo
//

import UIKit

final class XXSceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UINavigationController(rootViewController: XXMainViewController())
        window.makeKeyAndVisible()
        self.window = window
    }
}
