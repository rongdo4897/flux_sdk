import Combine
import FluxSdk
import UIKit

final class WizardViewController: UIViewController {
    private let viewModel: WizardViewModel
    private var cancellables = Set<AnyCancellable>()

    private let stepLabel = UILabel()
    private let nameField = UITextField()
    private let emailField = UITextField()
    private let termsSwitch = UISwitch()
    private let errorLabel = UILabel()
    private let finishedLabel = UILabel()
    private let nextButton = UIButton(type: .system)
    private let backButton = UIButton(type: .system)
    private let skipButton = UIButton(type: .system)
    private let finishButton = UIButton(type: .system)
    private let restartButton = UIButton(type: .system)

    init(viewModel: WizardViewModel = .init(initialState: .init())) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit Wizard"
        view.backgroundColor = .systemBackground
        view.accessibilityIdentifier = "wizard.uikit.root"

        stepLabel.font = .preferredFont(forTextStyle: .headline)
        stepLabel.accessibilityIdentifier = "wizard.uikit.step"

        nameField.borderStyle = .roundedRect
        nameField.placeholder = "Tên"
        nameField.accessibilityIdentifier = "wizard.uikit.name"
        nameField.addTarget(self, action: #selector(nameChanged), for: .editingChanged)

        emailField.borderStyle = .roundedRect
        emailField.placeholder = "Email"
        emailField.autocapitalizationType = .none
        emailField.accessibilityIdentifier = "wizard.uikit.email"
        emailField.addTarget(self, action: #selector(emailChanged), for: .editingChanged)

        termsSwitch.accessibilityIdentifier = "wizard.uikit.terms"
        termsSwitch.addTarget(self, action: #selector(toggleTerms), for: .valueChanged)

        errorLabel.textColor = .systemRed
        errorLabel.numberOfLines = 0
        finishedLabel.numberOfLines = 0
        finishedLabel.accessibilityIdentifier = "wizard.uikit.finished"

        configure(nextButton, title: "Next", id: "wizard.uikit.next", action: #selector(tapNext))
        configure(backButton, title: "Back", id: "wizard.uikit.back", action: #selector(tapBack))
        configure(skipButton, title: "Skip email", id: "wizard.uikit.skip", action: #selector(tapSkip))
        configure(finishButton, title: "Finish", id: "wizard.uikit.finish", action: #selector(tapFinish))
        configure(restartButton, title: "Restart", id: "wizard.uikit.restart", action: #selector(tapRestart))

        let termsRow = UIStackView(arrangedSubviews: [
            { let l = UILabel(); l.text = "Đồng ý điều khoản"; return l }(),
            termsSwitch,
        ])
        termsRow.axis = .horizontal
        termsRow.distribution = .equalSpacing

        let nav = UIStackView(arrangedSubviews: [backButton, skipButton, nextButton, finishButton, restartButton])
        nav.axis = .horizontal
        nav.spacing = 8
        nav.distribution = .fillEqually

        let stack = UIStackView(arrangedSubviews: [
            stepLabel, nameField, emailField, termsRow, errorLabel, finishedLabel, nav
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
        viewModel.onEvent.receive(on: DispatchQueue.main).sink { [weak self] output in
            switch output {
            case .render(let state): self?.apply(state)
            case .completed(let name, let email):
                self?.finishedLabel.text = "Completed: \(name) / \(email)"
            }
        }.store(in: &cancellables)
        viewModel.send(.input(.appear))
    }

    private func configure(_ button: UIButton, title: String, id: String, action: Selector) {
        button.setTitle(title, for: .normal)
        button.accessibilityIdentifier = id
        button.addTarget(self, action: action, for: .touchUpInside)
    }

    private func apply(_ state: WizardState) {
        stepLabel.text = "Bước \(state.stepIndex + 1)/\(state.stepCount): \(state.stepTitle)"
        if nameField.text != state.name { nameField.text = state.name }
        if emailField.text != state.email { emailField.text = state.email }
        termsSwitch.isOn = state.acceptedTerms
        errorLabel.text = state.errorMessage
        errorLabel.isHidden = state.errorMessage == nil

        nameField.isHidden = state.stepIndex != 0
        emailField.isHidden = state.stepIndex != 1
        termsSwitch.superview?.isHidden = state.stepIndex != 2
        finishedLabel.isHidden = !state.isFinished && state.stepIndex != 3

        backButton.isEnabled = state.canGoBack
        nextButton.isHidden = state.isFinished || state.stepIndex >= 2
        skipButton.isHidden = state.stepIndex != 1
        finishButton.isHidden = state.stepIndex != 2
        restartButton.isHidden = !state.isFinished
    }

    @objc private func nameChanged() { viewModel.send(.input(.nameChanged(nameField.text ?? ""))) }
    @objc private func emailChanged() { viewModel.send(.input(.emailChanged(emailField.text ?? ""))) }
    @objc private func toggleTerms() { viewModel.send(.input(.toggleTerms)) }
    @objc private func tapNext() { viewModel.send(.input(.next)) }
    @objc private func tapBack() { viewModel.send(.input(.back)) }
    @objc private func tapSkip() { viewModel.send(.input(.skip)) }
    @objc private func tapFinish() { viewModel.send(.input(.finish)) }
    @objc private func tapRestart() { viewModel.send(.input(.restart)) }
}
