//
//  UIAlertController+SaveFailure.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-18.
//

import UIKit

/// 저장 실패의 원인과 같은 값으로 다시 저장하는 동작 — 뷰모델이 만들고, 화면이 saveFailureAlert로 원인별 문구와 다시 시도 버튼을 만든다
struct SaveFailure {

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

/// 저장 실패 알럿 — 제목만 화면별로 다르고, 원인별 문구와 취소·다시 시도 버튼은 마이페이지·약속 목록·지난 약속에서 같이 쓴다
extension UIAlertController {

    static func saveFailureAlert(title: String, failure: SaveFailure) -> UIAlertController {
        let message = failure.isNetworkError
            ? "네트워크 연결을 확인한 뒤 다시 시도해 주세요."
            : "잠시 후 다시 시도해 주세요."

        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "취소", style: .cancel))
        let retryAction = UIAlertAction(title: "다시 시도", style: .default) { _ in
            failure.retry()
        }
        alert.addAction(retryAction)
        alert.preferredAction = retryAction
        return alert
    }

    static func appointmentNotificationSaveFailureAlert(_ failure: SaveFailure) -> UIAlertController {
        saveFailureAlert(title: "알림 설정이 바뀌지 않았어요", failure: failure)
    }

}
