import FluxSdk
import SwiftUI

struct TodoView: View {
    @StateObject private var viewModel: TodoViewModel

    init(viewModel: @autoclosure @escaping () -> TodoViewModel = .init(initialState: .init())) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("Việc mới", text: draftBinding)
                        .accessibilityIdentifier("todo.swiftui.draft")
                    Button("Thêm") { viewModel.send(.input(.add)) }
                        .disabled(!viewModel.state.canAdd)
                        .accessibilityIdentifier("todo.swiftui.add")
                }
                Picker("Filter", selection: filterBinding) {
                    ForEach(TodoFilter.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                Button("Xóa Done", role: .destructive) { viewModel.send(.input(.clearCompleted)) }
                if let message = viewModel.state.lastMessage {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section("Items (\(viewModel.state.visibleItems.count))") {
                ForEach(viewModel.state.visibleItems) { item in
                    Button {
                        viewModel.send(.input(.toggle(item.id)))
                    } label: {
                        HStack {
                            Text(item.title).foregroundStyle(.primary)
                            Spacer()
                            if item.isDone { Image(systemName: "checkmark") }
                        }
                    }
                    .accessibilityIdentifier("todo.swiftui.row.\(item.id)")
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        viewModel.send(.input(.delete(viewModel.state.visibleItems[index].id)))
                    }
                }
            }
        }
        .navigationTitle("SwiftUI Todo")
        .onAppear { viewModel.send(.input(.appear)) }
    }

    private var draftBinding: Binding<String> {
        Binding(
            get: { viewModel.state.draft },
            set: { viewModel.send(.input(.draftChanged($0))) }
        )
    }

    private var filterBinding: Binding<TodoFilter> {
        Binding(
            get: { viewModel.state.filter },
            set: { viewModel.send(.input(.setFilter($0))) }
        )
    }
}
