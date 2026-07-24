import FluxSdk
import SwiftUI

struct FormView: View {
    @StateObject private var viewModel: FormViewModel

    init(viewModel: @autoclosure @escaping () -> FormViewModel = .init(initialState: .init())) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        Form {
            Section("Nội dung") {
                TextField("Tiêu đề *", text: titleBinding)
                    .accessibilityIdentifier("form.swiftui.title")
                TextField("Ghi chú", text: noteBinding)
            }
            if let error = viewModel.state.errorMessage {
                Section {
                    Text(error).foregroundStyle(.red)
                }
            }
            if let success = viewModel.state.successMessage {
                Section {
                    Text(success).foregroundStyle(.green)
                }
            }
            Section {
                Button {
                    viewModel.send(.input(.tapSubmit))
                } label: {
                    HStack {
                        Text("Gửi")
                        if viewModel.state.isLoading {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(!viewModel.state.canSubmit)
                .accessibilityIdentifier("form.swiftui.submit")
            }
            Section {
                Text("Đã gửi thành công: \(viewModel.state.submitCount) lần")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("SwiftUI Form")
        .onAppear { viewModel.send(.input(.appear)) }
    }

    private var titleBinding: Binding<String> {
        Binding(
            get: { viewModel.state.title },
            set: { viewModel.send(.input(.titleChanged($0))) }
        )
    }

    private var noteBinding: Binding<String> {
        Binding(
            get: { viewModel.state.note },
            set: { viewModel.send(.input(.noteChanged($0))) }
        )
    }
}
