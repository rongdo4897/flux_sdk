import FluxSdk
import SwiftUI

struct CounterView: View {
    @StateObject private var viewModel: CounterViewModel
    @State private var limitMessage: String?

    init(viewModel: @autoclosure @escaping () -> CounterViewModel = .init(initialState: .init())) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        Form {
            Section("Giá trị") {
                Text("\(viewModel.state.value)")
                    .font(.system(size: 44, weight: .bold, design: .monospaced))
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("counter.swiftui.value")
                Text("Last: \(viewModel.state.lastOp)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Step") {
                Picker("Step", selection: stepBinding) {
                    Text("1").tag(1)
                    Text("5").tag(5)
                    Text("10").tag(10)
                }
                .pickerStyle(.segmented)
            }
            Section {
                Button("+ Tăng") { viewModel.send(.input(.increment)) }
                    .accessibilityIdentifier("counter.swiftui.increment")
                Button("− Giảm") { viewModel.send(.input(.decrement)) }
                Button("Reset", role: .destructive) { viewModel.send(.input(.reset)) }
            }
        }
        .navigationTitle("SwiftUI Counter")
        .onAppear { viewModel.send(.input(.appear)) }
        .onReceive(viewModel.onEvent) { output in
            if case .didHitLimit(let value) = output {
                limitMessage = "Đã chạm giới hạn: \(value)"
            }
        }
        .alert("Giới hạn", isPresented: Binding(
            get: { limitMessage != nil },
            set: { if !$0 { limitMessage = nil } }
        )) {
            Button("OK", role: .cancel) { limitMessage = nil }
        } message: {
            Text(limitMessage ?? "")
        }
    }

    private var stepBinding: Binding<Int> {
        Binding(
            get: { viewModel.state.step },
            set: { viewModel.send(.input(.stepChanged($0))) }
        )
    }
}
