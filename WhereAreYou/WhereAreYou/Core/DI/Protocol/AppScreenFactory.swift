//
//  AppScreenFactory.swift
//  WhereAreYou
//
//  Created by 김성훈 on 9/7/26.
//

protocol AppScreenFactory: AnyObject {

    func makeLoginViewController() -> LoginViewController
    func makeNicknameInputViewController(suggestedNickname: String?) -> NicknameInputViewController

}

extension ScreenFactory: AppScreenFactory { }
