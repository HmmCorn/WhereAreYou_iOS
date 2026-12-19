//
//  String+Nickname.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-20.
//

import Foundation

/// 닉네임 입력 규칙 — 회원가입 닉네임 입력과 프로필 편집 화면이 함께 쓴다
extension String {

    /// 앞뒤 공백을 뺀 닉네임. 남는 글자가 없으면 쓸 수 없는 닉네임이라 nil
    var validNickname: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

}
