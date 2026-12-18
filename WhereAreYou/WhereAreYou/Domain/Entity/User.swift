//
//  User.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-07-14.
//

import Foundation

struct User: Hashable {

    let id: String
    let nickname: String
    let profileImage: String
    let defaultTransportMode: TransportType
    let locationSharingScope: LocationSharingScope
    let isNotificationEnabled: Bool
    let appointmentsNotification: [String: Bool]

    /// 약속별 알림 설정 — 저장된 값이 없으면 켜진 것으로 본다
    func isAppointmentNotificationEnabled(appointmentID: String) -> Bool {
        appointmentsNotification[appointmentID] ?? true
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: User, rhs: User) -> Bool {
        lhs.id == rhs.id
    }

}
