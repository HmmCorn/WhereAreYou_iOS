//
//  UpdateAppointmentNotificationUseCase.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-18.
//

import Foundation

/// 내 약속별 알림 설정을 켜거나 끈다 — 약속 목록·지난 약속 메뉴와 마이페이지 약속별 알림 화면이 함께 쓴다
final class UpdateAppointmentNotificationUseCase {

    private let authRepository: AuthRepository
    private let userRepository: UserRepository

    init(authRepository: AuthRepository, userRepository: UserRepository) {
        self.authRepository = authRepository
        self.userRepository = userRepository
    }

    func execute(appointmentID: String, isEnabled: Bool) async throws {
        guard let userID = authRepository.currentUserID else {
            throw AppError.notAuthenticated
        }
        try await userRepository.updateAppointmentNotification(
            userID: userID,
            appointmentID: appointmentID,
            isEnabled: isEnabled
        )
    }

}
