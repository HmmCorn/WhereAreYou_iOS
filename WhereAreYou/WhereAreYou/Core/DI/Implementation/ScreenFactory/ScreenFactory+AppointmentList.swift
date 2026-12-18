//
//  ScreenFactory+AppointmentList.swift
//  WhereAreYou
//
//  Created by 김성훈 on 9/7/26.
//

extension ScreenFactory {

    func makeAppointmentListViewController() -> AppointmentListViewController {
        let authRepository = container.resolve(AuthRepository.self)
        let userRepository = container.resolve(UserRepository.self)
        let viewModel = AppointmentListViewModel(
            fetchMyAppointmentsUseCase: FetchMyAppointmentsUseCase(
                repository: container.resolve(AppointmentRepository.self)
            ),
            fetchMyUserUseCase: FetchMyUserUseCase(
                authRepository: authRepository,
                userRepository: userRepository
            ),
            updateAppointmentNotificationUseCase: UpdateAppointmentNotificationUseCase(
                authRepository: authRepository,
                userRepository: userRepository
            ),
            leaveAppointmentUseCase: LeaveAppointmentUseCase(
                repository: container.resolve(AppointmentRepository.self)
            )
        )
        return AppointmentListViewController(viewModel: viewModel)
    }

    func makePastAppointmentListViewController() -> PastAppointmentListViewController {
        let authRepository = container.resolve(AuthRepository.self)
        let userRepository = container.resolve(UserRepository.self)
        let viewModel = PastAppointmentListViewModel(
            fetchMyAppointmentsUseCase: FetchMyAppointmentsUseCase(
                repository: container.resolve(AppointmentRepository.self)
            ),
            fetchMyUserUseCase: FetchMyUserUseCase(
                authRepository: authRepository,
                userRepository: userRepository
            ),
            updateAppointmentNotificationUseCase: UpdateAppointmentNotificationUseCase(
                authRepository: authRepository,
                userRepository: userRepository
            ),
            leaveAppointmentUseCase: LeaveAppointmentUseCase(
                repository: container.resolve(AppointmentRepository.self)
            )
        )
        return PastAppointmentListViewController(viewModel: viewModel)
    }

}
