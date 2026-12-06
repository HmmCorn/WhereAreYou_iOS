//
//  AppointmentSummary.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-06.
//

import Foundation

/// 목록 화면용 약속 요약 — 참여자 프로필 없이 인원 수만 담아, 목록 조회 때 사용자 문서를 읽지 않는다.
/// 참여자 프로필이 필요하면 fetchAppointment로 Appointment를 조회한다
struct AppointmentSummary {

    let id: String
    let name: String
    let dateTime: Date
    let place: Place?
    let participantCount: Int

}
