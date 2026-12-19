//
//  CreateMyUserUseCase.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-20.
//

import Foundation

/// 회원가입 마지막 단계 — 인증을 마친 내 계정의 유저 문서를 입력한 닉네임으로 만든다
final class CreateMyUserUseCase {

    private let authRepository: AuthRepository
    private let userRepository: UserRepository

    init(authRepository: AuthRepository, userRepository: UserRepository) {
        self.authRepository = authRepository
        self.userRepository = userRepository
    }

    func execute(nickname: String) async throws -> User {
        guard let userID = authRepository.currentUserID else {
            throw AppError.notAuthenticated
        }
        return try await userRepository.createUserIfNeeded(userID: userID, nickname: nickname)
    }

}
