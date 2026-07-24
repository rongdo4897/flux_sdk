import FluxSdk
import SwiftUI

struct WizardView: View {
    @StateObject private var viewModel: WizardViewModel
    @State private var completedText: String?

    init(viewModel: @autoclosure @escaping () -> WizardViewModel = .init(initialState: .init())) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        Form {
            Section("Bước \(viewModel.state.stepIndex + 1)/\(viewModel.state.stepCount)") {
                Text(viewModel.state.stepTitle).font(.headline)
            }

            if viewModel.state.stepIndex == 0 {
                Section {
                    TextField("Tên", text: nameBinding)
                        .accessibilityIdentifier("wizard.swiftui.name")
                }
            }
            if viewModel.state.stepIndex == 1 {
                Section {
                    TextField("Email", text: emailBinding)
                        .textInputAutocapitalization(.never)
                        .accessibilityIdentifier("wizard.swiftui.email")
                }
            }
            if viewModel.state.stepIndex == 2 {
                Section {
                    Toggle("Đồng ý điều khoản", isOn: termsBinding)
                        .accessibilityIdentifier("wizard.swiftui.terms")
                }
            }
            if viewModel.state.isFinished || viewModel.state.stepIndex == 3 {
                Section {
                    Text(completedText ?? "Hoàn tất")
                        .accessibilityIdentifier("wizard.swiftui.finished")
                }
            }

            if let error = viewModel.state.errorMessage {
                Section { Text(error).foregroundStyle(.red) }
            }

            Section {
                HStack {
                    Button("Back") { viewModel.send(.input(.back)) }
                        .disabled(!viewModel.state.canGoBack)
                    Spacer()
                    if viewModel.state.stepIndex == 1 {
                        Button("Skip") { viewModel.send(.input(.skip)) }
                            .accessibilityIdentifier("wizard.swiftui.skip")
                    }
                    if viewModel.state.stepIndex < 2 && !viewModel.state.isFinished {
                        Button("Next") { viewModel.send(.input(.next)) }
                            .accessibilityIdentifier("wizard.swiftui.next")
                    }
                    if viewModel.state.stepIndex == 2 {
                        Button("Finish") { viewModel.send(.input(.finish)) }
                            .accessibilityIdentifier("wizard.swiftui.finish")
                    }
                    if viewModel.state.isFinished {
                        Button("Restart") { viewModel.send(.input(.restart)) }
                    }
                }
            }
        }
        .navigationTitle("SwiftUI Wizard")
        .onAppear { viewModel.send(.input(.appear)) }
        .onReceive(viewModel.onEvent) { output in
            if case .completed(let name, let email) = output {
                completedText = "Completed: \(name) / \(email)"
            }
        }
    }

    private var nameBinding: Binding<String> {
        Binding(get: { viewModel.state.name }, set: { viewModel.send(.input(.nameChanged($0))) })
    }

    private var emailBinding: Binding<String> {
        Binding(get: { viewModel.state.email }, set: { viewModel.send(.input(.emailChanged($0))) })
    }

    private var termsBinding: Binding<Bool> {
        Binding(
            get: { viewModel.state.acceptedTerms },
            set: { _ in viewModel.send(.input(.toggleTerms)) }
        )
    }
}
