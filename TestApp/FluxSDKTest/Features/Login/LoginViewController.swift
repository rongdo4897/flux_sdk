import Combine
import FluxSdk
import UIKit

final class LoginViewController: UIViewController {
    private let viewModel: LoginViewModel
    private var cancellables = Set<AnyCancellable>()

    private let userField = UITextField()
    private let passField = UITextField()
    private let errorLabel = UILabel()
    private let statusLabel = UILabel()
    private let loginButton = UIButton(type: .system)
    private let logoutButton = UIButton(type: .system)
    private let spinner = UIActivityIndicatorView(style: .medium)

    init(viewModel: LoginViewModel = .init(initialState: .init())) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit Login"
        view.backgroundColor = .systemBackground
        view.accessibilityIdentifier = "login.uikit.root"

        userField.borderStyle = .roundedRect
        userField.placeholder = "Username"
        userField.accessibilityIdentifier = "login.uikit.username"
        userField.autocapitalizationType = .none
        userField.addTarget(self, action: #selector(userChanged), for: .editingChanged)

        passField.borderStyle = .roundedRect
        passField.placeholder = "Password (≥4, đúng: secret)"
        passField.isSecureTextEntry = true
        passField.accessibilityIdentifier = "login.uikit.password"
        passField.addTarget(self, action: #selector(passChanged), for: .editingChanged)

        errorLabel.textColor = .systemRed
        errorLabel.numberOfLines = 0
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 0
        statusLabel.accessibilityIdentifier = "login.uikit.status"

        loginButton.setTitle("Đăng nhập", for: .normal)
        loginButton.accessibilityIdentifier = "login.uikit.submit"
        loginButton.addTarget(self, action: #selector(tapLogin), for: .touchUpInside)

        logoutButton.setTitle("Đăng xuất", for: .normal)
        logoutButton.addTarget(self, action: #selector(tapLogout), for: .touchUpInside)

        spinner.hidesWhenStopped = true

        let stack = UIStackView(arrangedSubviews: [
            userField, passField, errorLabel, statusLabel, loginButton, logoutButton, spinner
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
                guard let self else { return }
                switch output {
                case .render(let state):
                    self.apply(state)
                case .showToast(let message):
                    let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
                    self.present(alert, animated: true)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { alert.dismiss(animated: true) }
                case .navigateHome(let username):
                    self.statusLabel.text = "Output navigateHome → \(username)"
                }
            }
            .store(in: &cancellables)

        viewModel.send(.input(.appear))
    }

    private func apply(_ state: LoginState) {
        if userField.text != state.username { userField.text = state.username }
        if passField.text != state.password { passField.text = state.password }
        errorLabel.text = state.errorMessage
        errorLabel.isHidden = state.errorMessage == nil
        loginButton.isEnabled = state.canLogin
        logoutButton.isEnabled = state.isLoggedIn
        statusLabel.text = state.isLoggedIn ? "Đã đăng nhập: \(state.username)" : "Chưa đăng nhập"
        if state.isLoading { spinner.startAnimating() } else { spinner.stopAnimating() }
    }

    @objc private func userChanged() { viewModel.send(.input(.usernameChanged(userField.text ?? ""))) }
    @objc private func passChanged() { viewModel.send(.input(.passwordChanged(passField.text ?? ""))) }
    @objc private func tapLogin() { viewModel.send(.input(.tapLogin)) }
    @objc private func tapLogout() { viewModel.send(.input(.tapLogout)) }
}
