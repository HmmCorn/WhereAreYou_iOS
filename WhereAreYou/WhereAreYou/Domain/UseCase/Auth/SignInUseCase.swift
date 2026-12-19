//
//  SignInUseCase.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-09-06.
//

import Foundation

/// 로그인 결과 — 유저 문서가 있으면 기존 유저, 없으면 닉네임을 입력받아야 하는 신규 유저
enum SignInResult {
    case existingUser(User)
    /// suggestedNickname은 인증 제공자가 준 이름이거나 계정에 저장해 둔 이름. 둘 다 없으면 nil
    case newUser(suggestedNickname: String?)
}

/// 로그인 유스케이스 — 인증 후 유저 문서가 있는지로 신규 가입을 판단한다. 유저 문서는 만들지 않는다 (CreateMyUserUseCase 담당)
final class SignInUseCase {

    private let signInService: SignInService
    private let authRepository: AuthRepository
    private let userRepository: UserRepository

    init(
        signInService: SignInService,
        authRepository: AuthRepository,
        userRepository: UserRepository
    ) {
        self.signInService = signInService
        self.authRepository = authRepository
        self.userRepository = userRepository
    }

    func execute() async throws -> SignInResult {
        let credential = try await signInService.signIn()
        let userID = try await authRepository.signIn(
            idToken: credential.idToken,
            nonce: credential.nonce
        )
        // 이름은 최초 인증 때만 받을 수 있어 바로 저장해 둔다. 실패해도 입력 화면에서 직접 쓸 수 있으므로 로그인은 계속한다
        if let nickname = credential.nickname {
            try? await authRepository.saveSuggestedNickname(nickname)
        }
        do {
            return .existingUser(try await userRepository.fetchUser(userID: userID))
        } catch AppError.notFound {
            return .newUser(suggestedNickname: credential.nickname ?? authRepository.suggestedNickname)
        }
    }

}
