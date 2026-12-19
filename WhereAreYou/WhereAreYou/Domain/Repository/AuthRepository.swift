//
//  AuthRepository.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-09-03.
//

import Foundation

/// 인증 저장소 — Apple 로그인, 로그아웃, 현재 로그인 상태 확인
protocol AuthRepository {

    var currentUserID: String? { get }

    /// 로그인한 계정에 저장해 둔 이름. 저장한 적이 없으면 nil
    var suggestedNickname: String? { get }

    func signIn(idToken: String, nonce: String) async throws -> String

    /// 가입을 마치기 전에 다시 로그인해도 닉네임 칸을 채울 수 있게 이름을 로그인한 계정에 저장한다
    func saveSuggestedNickname(_ nickname: String) async throws

    func signOut() throws

}
