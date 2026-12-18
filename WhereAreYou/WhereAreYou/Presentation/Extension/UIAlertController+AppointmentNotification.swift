//
//  UIAlertController+AppointmentNotification.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-18.
//

import UIKit

/// 약속별 알림 저장 실패 알럿 — 약속 목록·지난 약속·마이페이지 약속별 알림 화면에서 같은 문구로 재사용
extension UIAlertController {

    static func appointmentNotificationSaveFailureAlert(_ failure: AppointmentNotificationSaveFailure) -> UIAlertController {
        let message = failure.isNetworkError
            ? "네트워크 연결을 확인한 뒤 다시 시도해 주세요."
            : "잠시 후 다시 시도해 주세요."

        let alert = UIAlertController(title: "알림 설정이 바뀌지 않았어요", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "취소", style: .cancel))
        let retryAction = UIAlertAction(title: "다시 시도", style: .default) { _ in
            failure.retry()
        }
        alert.addAction(retryAction)
        alert.preferredAction = retryAction
        return alert
    }

}
