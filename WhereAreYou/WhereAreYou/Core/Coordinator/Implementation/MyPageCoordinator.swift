//
//  MyPageCoordinator.swift
//  WhereAreYou
//
//  Created by 김성훈 on 9/3/26.
//

import Combine
import UIKit

final class MyPageCoordinator: NavigationCoordinator, MyPageCoordinating {

    let navigationController: UINavigationController
    private let screenFactory: MyPageScreenFactory
    var onSignOut: (() -> Void)?

    init(
        navigationController: UINavigationController,
        screenFactory: ScreenFactory = .shared
    ) {
        self.navigationController = navigationController
        self.screenFactory = screenFactory
    }

    func start() {
        let viewController = screenFactory.makeMyPageViewController()
        viewController.coordinator = self
        navigationController.setViewControllers([viewController], animated: false)
    }

    // MARK: - Profile Edit

    func showProfileEdit(
        nickname: String,
        profileImageName: String,
        onProfileSaved: @escaping (_ nickname: String, _ profileImageName: String) -> Void
    ) {
        let viewController = ProfileEditViewController(nickname: nickname, profileImageName: profileImageName)
        viewController.onProfileSaved = onProfileSaved
        push(viewController)
    }

    // MARK: - Location Sharing Selection

    func showLocationSharingSelection(
        selectedOption: LocationSharingOption,
        onOptionSelected: @escaping (LocationSharingOption) -> Void
    ) {
        let viewController = LocationSharingSelectionViewController(selectedOption: selectedOption)
        viewController.onOptionSelected = onOptionSelected
        push(viewController)
    }

    // MARK: - Location Permission

    func showLocationPermission() {
        push(screenFactory.makeLocationPermissionViewController())
    }

    // MARK: - Sign Out

    func signOut() {
        onSignOut?()
    }

    // MARK: - Appointment Notification List

    func showAppointmentNotificationList(
        items: AnyPublisher<[AppointmentListItem], Never>,
        savingIDs: AnyPublisher<Set<String>, Never>,
        onToggle: @escaping (String) -> Void
    ) {
        push(AppointmentNotificationListViewController(items: items, savingIDs: savingIDs, onToggle: onToggle))
    }

}
