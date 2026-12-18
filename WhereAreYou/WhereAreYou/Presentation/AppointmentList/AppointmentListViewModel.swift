//
//  AppointmentListViewModel.swift
//  WhereAreYou
//
//  Created by 김성훈 on 7/21/26.
//

import Foundation
import Combine

// MARK: - 약속 목록 화면(탭)의 데이터
//       - "오늘 약속"은 date가 오늘 날짜(같은 day)인 약속, "예정된 약속"은 그 외 미래 약속
//       - 오늘 약속이 없으면 todayAppointments가 빈 배열이 되고, 화면은 헤더 없이 예정된 약속만 표시

final class AppointmentListViewModel {

    private(set) var todayAppointments: [AppointmentListItem] = []
    private(set) var upcomingAppointments: [AppointmentListItem] = []

    @Published private(set) var loadResult: Result<Void, Error>?
    @Published private(set) var leaveResult: Result<Void, Error>?
    @Published private(set) var notificationSaveFailure: AppointmentNotificationSaveFailure?

    private var leavingIDs: Set<String> = []
    /// 알림 저장 중인 약속 — 저장이 끝나기 전엔 다시 바꾸지 않고, 조회 결과로 덮어쓰지 않는다
    private var savingNotificationIDs: Set<String> = []
    private let fetchMyAppointmentsUseCase: FetchMyAppointmentsUseCase
    private let fetchMyUserUseCase: FetchMyUserUseCase
    private let updateAppointmentNotificationUseCase: UpdateAppointmentNotificationUseCase
    private let leaveAppointmentUseCase: LeaveAppointmentUseCase

    init(
        fetchMyAppointmentsUseCase: FetchMyAppointmentsUseCase,
        fetchMyUserUseCase: FetchMyUserUseCase,
        updateAppointmentNotificationUseCase: UpdateAppointmentNotificationUseCase,
        leaveAppointmentUseCase: LeaveAppointmentUseCase
    ) {
        self.fetchMyAppointmentsUseCase = fetchMyAppointmentsUseCase
        self.fetchMyUserUseCase = fetchMyUserUseCase
        self.updateAppointmentNotificationUseCase = updateAppointmentNotificationUseCase
        self.leaveAppointmentUseCase = leaveAppointmentUseCase
    }

    func loadAppointments() {
        Task { @MainActor in
            do {
                async let appointments = fetchMyAppointmentsUseCase.execute(
                    from: Calendar.current.startOfDay(for: Date()),
                    to: nil
                )
                async let user = fetchMyUserUseCase.execute()
                let (loadedAppointments, me) = try await (appointments, user)
                let items = loadedAppointments.map { appointment in
                    AppointmentListItem(
                        appointment: appointment,
                        isNotificationEnabled: savingNotificationIDs.contains(appointment.id)
                            ? item(id: appointment.id)?.isNotificationEnabled ?? true
                            : me.isAppointmentNotificationEnabled(appointmentID: appointment.id)
                    )
                }
                todayAppointments = items.filter { Calendar.current.isDateInToday($0.date) }
                upcomingAppointments = items.filter { !Calendar.current.isDateInToday($0.date) }
                loadResult = .success(())
            } catch {
                loadResult = .failure(error)
            }
        }
    }

    /// 화면에 먼저 반영하고 저장한다. 실패하면 되돌리고 notificationSaveFailure를 발행한다
    func toggleNotification(id: String) {
        guard let item = item(id: id), savingNotificationIDs.insert(id).inserted else { return }
        let isEnabled = !item.isNotificationEnabled
        setNotification(isEnabled, id: id)

        Task { @MainActor in
            defer { savingNotificationIDs.remove(id) }
            do {
                try await updateAppointmentNotificationUseCase.execute(appointmentID: id, isEnabled: isEnabled)
            } catch {
                setNotification(!isEnabled, id: id)
                notificationSaveFailure = AppointmentNotificationSaveFailure(error: error) { [weak self] in
                    self?.toggleNotification(id: id)
                }
            }
        }
    }

    func item(id: String) -> AppointmentListItem? {
        todayAppointments.first { $0.id == id } ?? upcomingAppointments.first { $0.id == id }
    }

    func notificationMenuTitle(for item: AppointmentListItem) -> String {
        item.isNotificationEnabled ? "알림 끄기" : "알림 켜기"
    }

    func notificationMenuIcon(for item: AppointmentListItem) -> String {
        item.isNotificationEnabled ? "bell.slash" : "bell"
    }

    func leave(id: String) {
        guard leavingIDs.insert(id).inserted else { return }
        Task { @MainActor in
            defer { leavingIDs.remove(id) }
            do {
                try await leaveAppointmentUseCase.execute(appointmentID: id)
                todayAppointments.removeAll { $0.id == id }
                upcomingAppointments.removeAll { $0.id == id }
                leaveResult = .success(())
            } catch {
                leaveResult = .failure(error)
            }
        }
    }

    private func setNotification(_ isEnabled: Bool, id: String) {
        if let index = todayAppointments.firstIndex(where: { $0.id == id }) {
            todayAppointments[index] = todayAppointments[index].with(isNotificationEnabled: isEnabled)
        } else if let index = upcomingAppointments.firstIndex(where: { $0.id == id }) {
            upcomingAppointments[index] = upcomingAppointments[index].with(isNotificationEnabled: isEnabled)
        }
    }

}
