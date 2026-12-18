//
//  AppointmentNotificationListViewController.swift
//  WhereAreYou
//
//  Created by 김성훈 on 7/25/26.
//

import Combine
import UIKit

final class AppointmentNotificationListViewController: UIViewController {

    private static let cardSpacing: CGFloat = 16

    private let items: AnyPublisher<[AppointmentListItem], Never>
    private let savingIDs: AnyPublisher<Set<String>, Never>
    private let onToggle: (String) -> Void
    private var cancellables = Set<AnyCancellable>()

    private let scrollView = UIScrollView()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = Self.cardSpacing
        return stack
    }()

    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "알림을 설정할 약속이 없습니다."
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.isHidden = true
        return label
    }()

    /// items는 저장 실패로 되돌아간 값도 다시 보내므로 바뀔 때마다 카드를 다시 그린다.
    /// savingIDs에 있는 약속은 저장이 끝날 때까지 스위치를 비활성화한다
    init(
        items: AnyPublisher<[AppointmentListItem], Never>,
        savingIDs: AnyPublisher<Set<String>, Never>,
        onToggle: @escaping (String) -> Void
    ) {
        self.items = items
        self.savingIDs = savingIDs
        self.onToggle = onToggle
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented — use init(items:savingIDs:onToggle:)")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "약속별 알림"
        view.backgroundColor = .systemBackground
        setUpLayout()
        bindItems()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    private func setUpLayout() {
        [scrollView, emptyLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 8),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 20),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -16),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -40),

            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    private func bindItems() {
        items.combineLatest(savingIDs)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] items, savingIDs in
                self?.reloadCards(items: items, savingIDs: savingIDs)
            }
            .store(in: &cancellables)
    }

    private func reloadCards(items: [AppointmentListItem], savingIDs: Set<String>) {
        contentStack.arrangedSubviews.forEach {
            contentStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        emptyLabel.isHidden = !items.isEmpty
        scrollView.isHidden = items.isEmpty

        items.forEach { addCard(for: $0, isSaving: savingIDs.contains($0.id)) }
    }

    private func addCard(for item: AppointmentListItem, isSaving: Bool) {
        let card = AppointmentNotificationCard(item: item)
        card.isNotificationToggleEnabled = !isSaving
        card.onNotificationToggle = { [weak self] _ in
            self?.onToggle(item.id)
        }
        contentStack.addArrangedSubview(card)
    }

}
