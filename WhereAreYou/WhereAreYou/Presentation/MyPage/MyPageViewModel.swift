//
//  MyPageViewModel.swift
//  WhereAreYou
//
//  Created by 김성훈 on 7/25/26.
//

import Combine
import Foundation

// MARK: - 마이페이지 화면(탭)의 데이터
//       - profile: 프로필 카드·위치 공유·전체 알림에 표시할 내 유저 정보
//         (수정은 화면에 먼저 반영하고, 진행 중인 저장이 모두 끝나면 서버 값으로 맞춘다.
//          그사이 실패가 있었으면 서버 값을 다시 읽어 맞춘 뒤 profileSaveFailure를 발행)
//       - appointmentNotifications: 약속별 알림 화면에서 쓸 약속 목록
//         (바꾸면 화면에 먼저 반영하고 저장하며, 실패하면 되돌린 뒤 appointmentNotificationSaveFailure를 발행)
//       - locationPermissionState: 위치 권한 상태를 표시용 타입으로 변환해 발행
//         (실제 CoreLocation 접근은 Data 계층이 담당하며, ObserveLocationPermissionUseCase를 통해 전달받음)
//       - liveActivityPermissionState: 실시간 현황 허용 상태를 표시용 타입으로 변환해 발행
//         (ActivityKit 접근은 Data 계층이 담당하며, ObserveLiveActivityPermissionUseCase를 통해 전달받음)

final class MyPageViewModel {

    @Published private(set) var profile: MyPageProfile?
    @Published private(set) var profileSaveFailure: ProfileSaveFailure?

    @Published private(set) var appointmentNotifications: [AppointmentListItem] = []
    @Published private(set) var appointmentNotificationSaveFailure: AppointmentNotificationSaveFailure?
    @Published private(set) var locationPermissionState: LocationPermissionState
    @Published private(set) var liveActivityPermissionState: LiveActivityPermissionState
    @Published private(set) var signOutResult: Result<Void, Error>?

    private let fetchMyUserUseCase: FetchMyUserUseCase
    private let updateMyUserUseCase: UpdateMyUserUseCase
    private let fetchMyAppointmentsUseCase: FetchMyAppointmentsUseCase
    private let updateAppointmentNotificationUseCase: UpdateAppointmentNotificationUseCase
    private let observeLocationPermissionUseCase: ObserveLocationPermissionUseCase
    private let observeLiveActivityPermissionUseCase: ObserveLiveActivityPermissionUseCase
    private let signOutUseCase: SignOutUseCase

    /// 저장 요청마다 올라가는 번호 — 늦게 도착한 이전 요청의 응답이 더 최신 응답을 덮어쓰지 않게 한다
    private var latestProfileSaveID = 0
    /// 서버에서 마지막으로 확인한 값과 그 값을 준 저장 요청 번호 (조회로 확인했으면 0)
    private var confirmedProfile: MyPageProfile?
    private var confirmedProfileSaveID = 0
    /// 아직 끝나지 않은 저장 수 — 0이 될 때 화면을 서버 값으로 맞춘다
    private var pendingProfileSaveCount = 0
    /// 진행 중인 저장들 사이에서 마지막으로 난 실패 — 모두 끝난 뒤 한 번만 알린다
    private var pendingProfileSaveFailure: ProfileSaveFailure?
    /// 알림 저장 중인 약속 — 저장이 끝나기 전엔 다시 바꾸지 않고, 조회 결과로 덮어쓰지 않는다
    private var savingNotificationIDs: Set<String> = []

    init(
        fetchMyUserUseCase: FetchMyUserUseCase,
        updateMyUserUseCase: UpdateMyUserUseCase,
        fetchMyAppointmentsUseCase: FetchMyAppointmentsUseCase,
        updateAppointmentNotificationUseCase: UpdateAppointmentNotificationUseCase,
        observeLocationPermissionUseCase: ObserveLocationPermissionUseCase,
        observeLiveActivityPermissionUseCase: ObserveLiveActivityPermissionUseCase,
        signOutUseCase: SignOutUseCase
    ) {
        self.fetchMyUserUseCase = fetchMyUserUseCase
        self.updateMyUserUseCase = updateMyUserUseCase
        self.fetchMyAppointmentsUseCase = fetchMyAppointmentsUseCase
        self.updateAppointmentNotificationUseCase = updateAppointmentNotificationUseCase
        self.observeLocationPermissionUseCase = observeLocationPermissionUseCase
        self.observeLiveActivityPermissionUseCase = observeLiveActivityPermissionUseCase
        self.signOutUseCase = signOutUseCase
        self.locationPermissionState = LocationPermissionState(observeLocationPermissionUseCase.currentStatus)
        self.liveActivityPermissionState = LiveActivityPermissionState(observeLiveActivityPermissionUseCase.currentStatus)

        bindLocationPermission()
        bindLiveActivityPermission()
    }

    func signOut() {
        Task { @MainActor in
            do {
                try await signOutUseCase.execute()
                signOutResult = .success(())
            } catch {
                signOutResult = .failure(error)
            }
        }
    }

}

// MARK: - 프로필

extension MyPageViewModel {

    /// 실패해도 알럿 없이 이전 값을 유지한다. 저장이 진행 중이면 저장이 끝날 때 맞추므로 반영하지 않는다
    func loadProfile() {
        Task { @MainActor in
            guard let user = try? await fetchMyUserUseCase.execute(),
                  pendingProfileSaveCount == 0
            else { return }
            confirmedProfile = MyPageProfile(user: user)
            profile = confirmedProfile
        }
    }

    func saveProfile(nickname: String, profileImageName: String) {
        guard let current = profile,
              nickname != current.nickname || profileImageName != current.profileImageName
        else { return }

        save(
            MyPageProfile(
                nickname: nickname,
                profileImageName: profileImageName,
                locationSharingOption: current.locationSharingOption,
                isNotificationEnabled: current.isNotificationEnabled
            ),
            item: .profile,
            retry: { [weak self] in self?.saveProfile(nickname: nickname, profileImageName: profileImageName) }
        ) {
            try await self.updateMyUserUseCase.execute(nickname: nickname, profileImage: profileImageName)
        }
    }

    func saveNotificationEnabled(_ isEnabled: Bool) {
        guard let current = profile, isEnabled != current.isNotificationEnabled else { return }

        save(
            MyPageProfile(
                nickname: current.nickname,
                profileImageName: current.profileImageName,
                locationSharingOption: current.locationSharingOption,
                isNotificationEnabled: isEnabled
            ),
            item: .notification,
            retry: { [weak self] in self?.saveNotificationEnabled(isEnabled) }
        ) {
            try await self.updateMyUserUseCase.execute(isNotificationEnabled: isEnabled)
        }
    }

    func saveLocationSharingOption(_ option: LocationSharingOption) {
        guard let current = profile, option != current.locationSharingOption else { return }

        save(
            MyPageProfile(
                nickname: current.nickname,
                profileImageName: current.profileImageName,
                locationSharingOption: option,
                isNotificationEnabled: current.isNotificationEnabled
            ),
            item: .locationSharing,
            retry: { [weak self] in self?.saveLocationSharingOption(option) }
        ) {
            try await self.updateMyUserUseCase.execute(locationSharingScope: option.scope)
        }
    }

    /// 바뀐 값을 먼저 화면에 반영하고 저장한다. 요청마다 되돌리지 않고, 진행 중인 저장이 모두 끝날 때 서버 값으로 맞춘다
    /// — 앞선 저장이 끝나기 전에 다음 저장이 시작되면 그 시점의 화면 값은 서버 값이 아니기 때문이다
    private func save(
        _ newProfile: MyPageProfile,
        item: ProfileSaveFailure.Item,
        retry: @escaping () -> Void,
        update: @escaping () async throws -> User
    ) {
        guard profile != nil else { return }

        latestProfileSaveID += 1
        let saveID = latestProfileSaveID
        pendingProfileSaveCount += 1
        profile = newProfile

        Task { @MainActor in
            do {
                let user = try await update()
                if saveID > confirmedProfileSaveID {
                    confirmedProfileSaveID = saveID
                    confirmedProfile = MyPageProfile(user: user)
                }
            } catch {
                let isNetworkError: Bool
                if case AppError.network = error {
                    isNetworkError = true
                } else {
                    isNetworkError = false
                }
                pendingProfileSaveFailure = ProfileSaveFailure(item: item, isNetworkError: isNetworkError, retry: retry)
            }

            pendingProfileSaveCount -= 1
            guard pendingProfileSaveCount == 0 else { return }
            await settleProfile()
        }
    }

    /// 진행 중인 저장이 모두 끝난 뒤 화면을 서버 값으로 맞춘다.
    /// 실패가 있었으면 응답만으로는 서버 값을 알 수 없어(쓰기 성공 후 읽기 실패 등) 다시 읽고, 그것도 실패하면 마지막으로 확인한 값을 쓴다
    @MainActor
    private func settleProfile() async {
        guard let failure = pendingProfileSaveFailure else {
            profile = confirmedProfile
            return
        }
        pendingProfileSaveFailure = nil

        let saveIDBeforeFetch = latestProfileSaveID
        let user = try? await fetchMyUserUseCase.execute()
        // 다시 읽는 사이 새 저장이 시작됐으면 맞추는 일은 그 저장이 끝날 때로 넘긴다
        if saveIDBeforeFetch == latestProfileSaveID {
            if let user {
                confirmedProfile = MyPageProfile(user: user)
            }
            profile = confirmedProfile
        }
        profileSaveFailure = failure
    }

}

// MARK: - 저장 실패

/// 저장에 실패한 항목과 원인, 같은 값으로 다시 저장하는 동작 — 화면이 알럿 문구와 다시 시도 버튼을 만드는 데 쓴다
struct ProfileSaveFailure {

    enum Item {
        case profile
        case locationSharing
        case notification
    }

    let item: Item
    let isNetworkError: Bool
    let retry: () -> Void

}

// MARK: - 약속별 알림

extension MyPageViewModel {

    func toggleNotification(id: String) {
        guard let item = appointmentNotifications.first(where: { $0.id == id }) else { return }
        guard savingNotificationIDs.insert(id).inserted else {
            // 저장 중이라 바꾸지 않았으므로 스위치가 화면 값으로 돌아가도록 목록을 다시 보낸다
            appointmentNotifications = appointmentNotifications
            return
        }
        let isEnabled = !item.isNotificationEnabled
        setAppointmentNotification(isEnabled, id: id)

        Task { @MainActor in
            defer { savingNotificationIDs.remove(id) }
            do {
                try await updateAppointmentNotificationUseCase.execute(appointmentID: id, isEnabled: isEnabled)
            } catch {
                setAppointmentNotification(!isEnabled, id: id)
                appointmentNotificationSaveFailure = AppointmentNotificationSaveFailure(error: error) { [weak self] in
                    self?.toggleNotification(id: id)
                }
            }
        }
    }

    /// 알림 행의 개수 표시에만 쓰여 실패해도 알럿 없이 이전 목록을 유지한다
    func loadAppointmentNotifications() {
        Task { @MainActor in
            async let appointments = fetchMyAppointmentsUseCase.execute(from: Date(), to: nil)
            async let user = fetchMyUserUseCase.execute()
            guard let (loadedAppointments, me) = try? await (appointments, user) else { return }

            appointmentNotifications = loadedAppointments.map { appointment in
                let currentValue = appointmentNotifications.first { $0.id == appointment.id }?.isNotificationEnabled
                return AppointmentListItem(
                    appointment: appointment,
                    isNotificationEnabled: savingNotificationIDs.contains(appointment.id)
                        ? currentValue ?? true
                        : me.isAppointmentNotificationEnabled(appointmentID: appointment.id)
                )
            }
        }
    }

    private func setAppointmentNotification(_ isEnabled: Bool, id: String) {
        guard let index = appointmentNotifications.firstIndex(where: { $0.id == id }) else { return }
        appointmentNotifications[index] = appointmentNotifications[index].with(isNotificationEnabled: isEnabled)
    }

}

// MARK: - 위치 권한

extension MyPageViewModel {

    private func bindLocationPermission() {
        observeLocationPermissionUseCase.statusPublisher
            .map(LocationPermissionState.init)
            .assign(to: &$locationPermissionState)
    }

}

// MARK: - 실시간 현황 권한

extension MyPageViewModel {

    private func bindLiveActivityPermission() {
        observeLiveActivityPermissionUseCase.statusPublisher
            .map(LiveActivityPermissionState.init)
            .assign(to: &$liveActivityPermissionState)
    }

}
