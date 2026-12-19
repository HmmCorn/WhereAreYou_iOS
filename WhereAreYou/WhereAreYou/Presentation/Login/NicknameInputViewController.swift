//
//  NicknameInputViewController.swift
//  WhereAreYou
//
//  Created by 이상유 on 2026-12-20.
//

import UIKit
import Combine

/// 닉네임 입력 화면 — 처음 가입하는 사용자가 로그인 직후 한 번 거치며, 완료해야 유저 문서가 만들어진다
final class NicknameInputViewController: UIViewController {

    // MARK: - Properties

    var onUserCreated: ((User) -> Void)?

    private let viewModel: NicknameInputViewModel
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init

    init(viewModel: NicknameInputViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented — use init(viewModel:)")
    }

    // MARK: - UI

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "닉네임을 정해 주세요"
        label.font = .boldPreferredFont(forTextStyle: .title1)
        label.textColor = .blue1
        label.numberOfLines = 0
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.text = "약속에 함께하는 사람들에게 보이는 이름이에요.\n마이페이지에서 언제든 바꿀 수 있어요."
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    private let nicknameField: UITextField = {
        let field = UITextField()
        field.font = .preferredFont(forTextStyle: .body)
        field.textAlignment = .center
        field.placeholder = "닉네임"
        field.backgroundColor = .white
        field.layer.cornerRadius = 12
        field.layer.shadowColor = UIColor.black.cgColor
        field.layer.shadowOpacity = 0.15
        field.layer.shadowRadius = 3
        field.layer.shadowOffset = CGSize(width: 0, height: 2)
        field.clearButtonMode = .whileEditing
        field.returnKeyType = .done
        field.enablesReturnKeyAutomatically = true
        return field
    }()

    private let startButton = UIButton.filled(
        title: "시작하기",
        background: .blue1,
        tint: .white,
        font: .body
    )

    // MARK: - Life Cycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        nicknameField.text = viewModel.initialNickname
        nicknameField.delegate = self
        setUpLayout()
        setUpDismissKeyboardGesture()
        setUpActions()
        bindViewModel()
    }

    // MARK: - Set Up

    private func setUpLayout() {
        [titleLabel, subtitleLabel, nicknameField, startButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 48),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),

            nicknameField.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 32),
            nicknameField.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            nicknameField.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            nicknameField.heightAnchor.constraint(equalToConstant: 48),

            startButton.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            startButton.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            startButton.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -24),
            startButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }

    private func setUpDismissKeyboardGesture() {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
    }

    @objc private func dismissKeyboard() { view.endEditing(true) }

    private func setUpActions() {
        nicknameField.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            updateControls(isSaving: viewModel.isSaving)
        }, for: .editingChanged)

        startButton.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            view.endEditing(true)
            viewModel.createUser(nickname: nicknameField.text ?? "")
        }, for: .touchUpInside)
    }

    private func bindViewModel() {
        viewModel.$createdUser
            .compactMap { $0 }
            .sink { [weak self] user in
                self?.onUserCreated?(user)
            }
            .store(in: &cancellables)

        viewModel.$saveFailure
            .compactMap { $0 }
            .sink { [weak self] failure in
                self?.present(
                    UIAlertController.saveFailureAlert(title: "닉네임을 저장하지 못했어요", failure: failure),
                    animated: true
                )
            }
            .store(in: &cancellables)

        viewModel.$isSaving
            .sink { [weak self] isSaving in
                self?.updateControls(isSaving: isSaving)
            }
            .store(in: &cancellables)
    }

    private func updateControls(isSaving: Bool) {
        nicknameField.isEnabled = !isSaving
        startButton.isEnabled = !isSaving && viewModel.isValid(nickname: nicknameField.text ?? "")
    }

}

// MARK: - UITextFieldDelegate

extension NicknameInputViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

}
