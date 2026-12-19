//
//  AppCoordinator.swift
//  WhereAreYou
//
//  Created by 김성훈 on 9/3/26.
//

import UIKit
import UserNotifications

/// 로그인 화면 표시, 신규 가입 시 닉네임 입력 화면을 거쳐 탭바로 전환 등 앱 최상위 화면전환을 담당
final class AppCoordinator: Coordinator {

    private let window: UIWindow
    private let screenFactory: ScreenFactory
    private let sessionValidationService: SessionValidationService
    private let fcmInstallationIDService: FCMInstallationIDService
    private var tabBarCoordinator: TabBarCoordinator?

    init(window: UIWindow, screenFactory: ScreenFactory = .shared) {
        self.window = window
        self.screenFactory = screenFactory
        self.sessionValidationService = screenFactory.container.resolve()
        self.fcmInstallationIDService = screenFactory.container.resolve()
    }

    func start() {
        if sessionValidationService.currentUserID != nil {
            showHome()
            validateUser()
        } else {
            showLogin()
        }
        window.makeKeyAndVisible()
    }

    // MARK: - 딥링크

    /// 로그인 전이면 무시한다
    func handle(deepLink: AppointmentDeepLink) {
        tabBarCoordinator?.handle(deepLink: deepLink)
    }

    // MARK: - 자동 로그인 검증

    private func validateUser() {
        Task { @MainActor in
            let result = await sessionValidationService.validate()
            switch result {
            case .valid:
                break
            case .networkError:
                self.showNetworkErrorAlert()
            case .invalid:
                self.switchToLogin()
            }
        }
    }

    private func showNetworkErrorAlert() {
        let alert = UIAlertController(
            title: "연결 오류",
            message: "네트워크 연결을 확인 후 다시 시도해 주세요.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "재시도", style: .default) { [weak self] _ in
            self?.validateUser()
        })
        alert.addAction(UIAlertAction(title: "로그아웃", style: .destructive) { [weak self] _ in
            self?.switchToLogin()
        })
        window.rootViewController?.present(alert, animated: true)
    }

    // MARK: - 초기 화면 설정

    private func showLogin() {
        window.rootViewController = makeLoginViewController()
    }

    private func showHome() {
        let coordinator = TabBarCoordinator()
        tabBarCoordinator = coordinator
        coordinator.onSignOut = { [weak self] in
            self?.switchToLogin()
        }
        coordinator.start()
        window.rootViewController = coordinator.tabBarController
        registerNotificationIfAuthorized()
    }

    // MARK: - 화면 전환

    private func switchToHome() {
        let coordinator = TabBarCoordinator()
        tabBarCoordinator = coordinator
        coordinator.onSignOut = { [weak self] in
            self?.switchToLogin()
        }
        coordinator.start()
        transition(to: coordinator.tabBarController)
        registerNotificationIfAuthorized()
    }

    private func switchToLogin() {
        tabBarCoordinator = nil
        transition(to: makeLoginViewController())
    }

    private func switchToNicknameInput(suggestedNickname: String?) {
        let viewController = screenFactory.makeNicknameInputViewController(suggestedNickname: suggestedNickname)
        viewController.onUserCreated = { [weak self] _ in
            self?.switchToHome()
        }
        transition(to: viewController)
    }

    private func transition(to viewController: UIViewController) {
        UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {
            self.window.rootViewController = viewController
        }
    }

    // MARK: - 알림 권한

    func registerNotificationIfAuthorized() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional:
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            case .denied:
                self?.deleteFCMInstallationID()
            default:
                self?.requestNotificationPermission()
            }
        }
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            guard granted else { return }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }

    private func deleteFCMInstallationID() {
        Task {
            try? await fcmInstallationIDService.deleteForCurrentUser()
        }
    }

    private func makeLoginViewController() -> LoginViewController {
        let loginViewController = screenFactory.makeLoginViewController()
        loginViewController.onLoginSuccess = { [weak self] _ in
            self?.switchToHome()
        }
        loginViewController.onNicknameRequired = { [weak self] suggestedNickname in
            self?.switchToNicknameInput(suggestedNickname: suggestedNickname)
        }
        return loginViewController
    }

}
