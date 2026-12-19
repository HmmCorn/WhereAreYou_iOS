//
//  NicknameInputViewModel.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-20.
//

import Foundation
import Combine

/// 닉네임 입력 화면의 데이터 — 닉네임 유효성 판단, 유저 문서 생성 요청과 결과 발행
@MainActor
final class NicknameInputViewModel {

    @Published private(set) var createdUser: User?
    @Published private(set) var saveFailure: SaveFailure?
    @Published private(set) var isSaving = false

    /// 입력 필드에 미리 채울 이름 — 받은 이름이 없으면 빈 문자열
    let initialNickname: String

    private let createMyUserUseCase: CreateMyUserUseCase

    init(suggestedNickname: String?, createMyUserUseCase: CreateMyUserUseCase) {
        self.initialNickname = suggestedNickname ?? ""
        self.createMyUserUseCase = createMyUserUseCase
    }

    func isValid(nickname: String) -> Bool {
        nickname.validNickname != nil
    }

    func createUser(nickname: String) {
        guard !isSaving, let validNickname = nickname.validNickname else { return }
        isSaving = true

        Task {
            defer { isSaving = false }
            do {
                createdUser = try await createMyUserUseCase.execute(nickname: validNickname)
            } catch {
                saveFailure = SaveFailure(error: error) { [weak self] in
                    self?.createUser(nickname: nickname)
                }
            }
        }
    }

}
