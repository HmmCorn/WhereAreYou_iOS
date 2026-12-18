//
//  AppointmentNotificationSaveFailure.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-18.
//

import Foundation

/// 약속별 알림 저장 실패 — 화면이 원인별 문구와 같은 값으로 다시 저장하는 버튼을 만드는 데 쓴다
struct AppointmentNotificationSaveFailure {

    let isNetworkError: Bool
    let retry: () -> Void

    init(error: Error, retry: @escaping () -> Void) {
        if case AppError.network = error {
            isNetworkError = true
        } else {
            isNetworkError = false
        }
        self.retry = retry
    }

}
