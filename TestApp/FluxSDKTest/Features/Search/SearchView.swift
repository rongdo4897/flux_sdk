import FluxSdk
import SwiftUI

struct SearchView: View {
    @StateObject private var viewModel: SearchViewModel
    @State private var opened: SearchItem?

    init(viewModel: @autoclosure @escaping () -> SearchViewModel = .init(initialState: .init())) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        List {
            Section {
                HStack {
                    TextField("Tìm title / tag", text: queryBinding)
                        .textInputAutocapitalization(.never)
                        .accessibilityIdentifier("search.swiftui.query")
                    if viewModel.state.isSearching {
                        ProgressView()
                    }
                }
                Text(viewModel.state.emptyHint)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Kết quả") {
                ForEach(viewModel.state.results) { item in
                    Button {
                        viewModel.send(.input(.tapResult(item.id)))
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title).foregroundStyle(.primary)
                            Text(item.tags.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("SwiftUI Search")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Clear") { viewModel.send(.input(.clearQuery)) }
            }
        }
        .onAppear { viewModel.send(.input(.appear)) }
        .onReceive(viewModel.onEvent) { output in
            if case .openResult(let item) = output {
                opened = item
                viewModel.send(.input(.clearSelection))
            }
        }
        .alert(opened?.title ?? "", isPresented: Binding(
            get: { opened != nil },
            set: { if !$0 { opened = nil } }
        )) {
            Button("OK", role: .cancel) { opened = nil }
        } message: {
            Text(opened?.tags.joined(separator: ", ") ?? "")
        }
    }

    private var queryBinding: Binding<String> {
        Binding(
            get: { viewModel.state.query },
            set: { viewModel.send(.input(.queryChanged($0))) }
        )
    }
}
