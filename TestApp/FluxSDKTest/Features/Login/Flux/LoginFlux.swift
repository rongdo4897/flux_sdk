import Foundation
import FluxSdk

struct LoginState: FluxState {
    var username: String = ""
    var password: String = ""
    var isLoading: Bool = false
    var errorMessage: String?
    var isLoggedIn: Bool = false

    var canLogin: Bool {
        !username.isEmpty && password.count >= 4 && !isLoading
    }

    init() {}
}

enum LoginAction: FluxAction {
    case setUsername(String)
    case setPassword(String)
    case setLoading(Bool)
    case loginSucceeded
    case loginFailed(String)
    case logout
}

enum LoginEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case usernameChanged(String)
        case passwordChanged(String)
        case tapLogin
        case tapLogout
    }

    enum Output {
        case render(LoginState)
        case showToast(String)
        case navigateHome(username: String)
    }

    var asInput: Input? {
        if case let .input(v) = self { return v }
        return nil
    }

    var asOutput: Output? {
        if case let .output(v) = self { return v }
        return nil
    }
}

struct LoginReducer: FluxReducer {
    typealias State = LoginState
    typealias Action = LoginAction

    init() {}

    func reduce(action: LoginAction, state: inout LoginState) {
        switch action {
        case .setUsername(let value):
            state.username = value
            state.errorMessage = nil
        case .setPassword(let value):
            state.password = value
            state.errorMessage = nil
        case .setLoading(let loading):
            state.isLoading = loading
        case .loginSucceeded:
            state.isLoading = false
            state.isLoggedIn = true
            state.errorMessage = nil
        case .loginFailed(let message):
            state.isLoading = false
            state.isLoggedIn = false
            state.errorMessage = message
        case .logout:
            state.isLoggedIn = false
            state.password = ""
            state.errorMessage = nil
        }
    }
}

final class LoginStore: FluxStore {
    typealias State = LoginState
    typealias Event = LoginEvent

    required init() {}

    var onEvent: ((LoginEvent.Output) -> Void)?
    private(set) var currentState = LoginState()
    private var last: LoginState?

    func accept(state: LoginState) {
        let previous = last
        currentState = state
        last = state
        if previous != state {
            onEvent?(.render(state))
        }
        if state.isLoggedIn, previous?.isLoggedIn != true {
            onEvent?(.showToast("Xin chào \(state.username)!"))
            onEvent?(.navigateHome(username: state.username))
        }
    }
}

protocol AuthServing {
    func login(username: String, password: String, completion: @escaping (Result<Void, Error>) -> Void)
}

struct AuthMockService: AuthServing {
    var delay: TimeInterval
    /// Password must equal this to succeed (default `secret`).
    var validPassword: String

    init(delay: TimeInterval = 0.35, validPassword: String = "secret") {
        self.delay = delay
        self.validPassword = validPassword
    }

    enum AuthError: LocalizedError {
        case invalidCredentials
        var errorDescription: String? { "Sai tài khoản hoặc mật khẩu (thử password: secret)." }
    }

    func login(username: String, password: String, completion: @escaping (Result<Void, Error>) -> Void) {
        let validPassword = self.validPassword
        let delay = self.delay
        let work = {
            if password == validPassword, !username.isEmpty {
                completion(.success(()))
            } else {
                completion(.failure(AuthError.invalidCredentials))
            }
        }
        if delay <= 0 {
            DispatchQueue.global().async(execute: work)
        } else {
            DispatchQueue.global().asyncAfter(deadline: .now() + delay, execute: work)
        }
    }
}

final class LoginActionCreator: FluxActionCreator {
    typealias State = LoginState
    typealias Action = LoginAction
    typealias Event = LoginEvent

    private let auth: AuthServing

    required convenience init() {
        self.init(auth: AuthMockService())
    }

    init(auth: AuthServing) {
        self.auth = auth
    }

    func handle(
        input: LoginEvent.Input,
        currentState: LoginState,
        sendAction: @escaping (LoginAction) -> Void
    ) {
        switch input {
        case .appear:
            break
        case .usernameChanged(let value):
            sendAction(.setUsername(value))
        case .passwordChanged(let value):
            sendAction(.setPassword(value))
        case .tapLogin:
            guard currentState.canLogin else {
                sendAction(.loginFailed("Nhập username và password (≥ 4 ký tự)."))
                return
            }
            sendAction(.setLoading(true))
            let username = currentState.username
            let password = currentState.password
            auth.login(username: username, password: password) { result in
                switch result {
                case .success:
                    sendAction(.loginSucceeded)
                case .failure(let error):
                    sendAction(.loginFailed(error.localizedDescription))
                }
            }
        case .tapLogout:
            sendAction(.logout)
        }
    }
}

typealias LoginViewModel = FluxViewModel<
    LoginState,
    LoginAction,
    LoginEvent,
    LoginStore,
    LoginReducer,
    LoginActionCreator
>
