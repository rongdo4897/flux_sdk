import Combine
import FluxSdk
import UIKit

final class FormViewController: UIViewController {
    private let viewModel: FormViewModel
    private var cancellables = Set<AnyCancellable>()

    private let titleField = UITextField()
    private let noteField = UITextField()
    private let errorLabel = UILabel()
    private let successLabel = UILabel()
    private let submitButton = UIButton(type: .system)
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let countLabel = UILabel()

    init(viewModel: FormViewModel = .init(initialState: .init())) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit Form"
        view.backgroundColor = .systemBackground
        view.accessibilityIdentifier = "form.uikit.root"

        titleField.borderStyle = .roundedRect
        titleField.placeholder = "Tiêu đề *"
        titleField.accessibilityIdentifier = "form.uikit.title"
        titleField.addTarget(self, action: #selector(titleChanged), for: .editingChanged)

        noteField.borderStyle = .roundedRect
        noteField.placeholder = "Ghi chú"
        noteField.addTarget(self, action: #selector(noteChanged), for: .editingChanged)

        errorLabel.textColor = .systemRed
        errorLabel.numberOfLines = 0
        successLabel.textColor = .systemGreen
        successLabel.numberOfLines = 0
        countLabel.font = .preferredFont(forTextStyle: .footnote)
        countLabel.textColor = .secondaryLabel

        submitButton.setTitle("Gửi", for: .normal)
        submitButton.accessibilityIdentifier = "form.uikit.submit"
        submitButton.addTarget(self, action: #selector(tapSubmit), for: .touchUpInside)
        spinner.hidesWhenStopped = true

        let stack = UIStackView(arrangedSubviews: [
            titleField, noteField, errorLabel, successLabel, submitButton, spinner, countLabel
        ])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])

        apply(viewModel.state)
        viewModel.onEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] output in
                switch output {
                case .render(let state):
                    self?.apply(state)
                case .showSuccess:
                    break
                }
            }
            .store(in: &cancellables)

        viewModel.send(.input(.appear))
    }

    private func apply(_ state: FormState) {
        if titleField.text != state.title { titleField.text = state.title }
        if noteField.text != state.note { noteField.text = state.note }
        errorLabel.text = state.errorMessage
        errorLabel.isHidden = state.errorMessage == nil
        successLabel.text = state.successMessage
        successLabel.isHidden = state.successMessage == nil
        submitButton.isEnabled = state.canSubmit
        countLabel.text = "Đã gửi thành công: \(state.submitCount) lần"
        if state.isLoading { spinner.startAnimating() } else { spinner.stopAnimating() }
    }

    @objc private func titleChanged() {
        viewModel.send(.input(.titleChanged(titleField.text ?? "")))
    }

    @objc private func noteChanged() {
        viewModel.send(.input(.noteChanged(noteField.text ?? "")))
    }

    @objc private func tapSubmit() {
        viewModel.send(.input(.tapSubmit))
    }
}
