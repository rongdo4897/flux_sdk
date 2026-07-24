import FluxSdk
import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel: LoginViewModel
    @State private var toast: String?
    @State private var homeUser: String?

    init(viewModel: @autoclosure @escaping () -> LoginViewModel = .init(initialState: .init())) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        Form {
            Section("Tài khoản") {
                TextField("Username", text: userBinding)
                    .textInputAutocapitalization(.never)
                    .accessibilityIdentifier("login.swiftui.username")
                SecureField("Password (secret)", text: passBinding)
                    .accessibilityIdentifier("login.swiftui.password")
            }
            if let error = viewModel.state.errorMessage {
                Section { Text(error).foregroundStyle(.red) }
            }
            Section {
                Button("Đăng nhập") { viewModel.send(.input(.tapLogin)) }
                    .disabled(!viewModel.state.canLogin)
                    .accessibilityIdentifier("login.swiftui.submit")
                if viewModel.state.isLoading { ProgressView() }
                if viewModel.state.isLoggedIn {
                    Button("Đăng xuất", role: .destructive) { viewModel.send(.input(.tapLogout)) }
                }
            }
            if let homeUser {
                Section("Output") {
                    Text("navigateHome → \(homeUser)")
                }
            }
        }
        .navigationTitle("SwiftUI Login")
        .onAppear { viewModel.send(.input(.appear)) }
        .onReceive(viewModel.onEvent) { output in
            switch output {
            case .showToast(let message):
                toast = message
            case .navigateHome(let username):
                homeUser = username
            case .render:
                break
            }
        }
        .alert("Toast", isPresented: Binding(
            get: { toast != nil },
            set: { if !$0 { toast = nil } }
        )) {
            Button("OK", role: .cancel) { toast = nil }
        } message: {
            Text(toast ?? "")
        }
    }

    private var userBinding: Binding<String> {
        Binding(
            get: { viewModel.state.username },
            set: { viewModel.send(.input(.usernameChanged($0))) }
        )
    }

    private var passBinding: Binding<String> {
        Binding(
            get: { viewModel.state.password },
            set: { viewModel.send(.input(.passwordChanged($0))) }
        )
    }
}
