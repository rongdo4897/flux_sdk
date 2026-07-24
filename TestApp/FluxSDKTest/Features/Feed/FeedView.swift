import FluxSdk
import SwiftUI

struct FeedView: View {
    @StateObject private var viewModel: FeedViewModel
    @State private var toast: String?

    init(viewModel: @autoclosure @escaping () -> FeedViewModel = .init(initialState: .init())) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        Group {
            if viewModel.state.isInitialLoading {
                ProgressView("Đang tải…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.state.showsError {
                errorContent
            } else if viewModel.state.isEmptyContent {
                emptyContent
            } else {
                listContent
            }
        }
        .navigationTitle("SwiftUI Feed")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Scenario") {
                    ForEach(FeedDemoScenario.allCases, id: \.self) { scenario in
                        Button(scenario.title) {
                            viewModel.send(.input(.changeScenario(scenario)))
                        }
                    }
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(viewModel.state.scenario.title) · \(viewModel.state.statusLine)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Last input: \(viewModel.state.lastActionLabel)")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear {
            viewModel.send(.input(.appear))
        }
        .onReceive(viewModel.onEvent) { output in
            switch output {
            case .showToast(let message):
                withAnimation { toast = message }
                viewModel.send(.input(.dismissToast))
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    withAnimation { toast = nil }
                }
            case .openDetail, .render:
                break
            }
        }
        .navigationDestination(item: selectedItemBinding) { item in
            FeedDetailView(item: item)
        }
    }

    private var selectedItemBinding: Binding<FeedItem?> {
        Binding(
            get: { viewModel.state.selectedItem },
            set: { newValue in
                if newValue == nil {
                    viewModel.send(.input(.clearSelection))
                }
            }
        )
    }

    private var listContent: some View {
        List {
            ForEach(viewModel.state.items) { item in
                Button {
                    viewModel.send(.input(.tapItem(item.id)))
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .foregroundStyle(.primary)
                        Text(item.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .onAppear {
                    if item.id == viewModel.state.items.last?.id {
                        viewModel.send(.input(.loadMore))
                    }
                }
            }

            if viewModel.state.phase == .loadingMore {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                .listRowSeparator(.hidden)
            } else if !viewModel.state.hasMore {
                Text("Hết danh sách")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowSeparator(.hidden)
            }

            if let error = viewModel.state.errorMessage, !viewModel.state.items.isEmpty {
                VStack(spacing: 8) {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                    Button("Thử lại") {
                        viewModel.send(.input(.retry))
                    }
                }
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .refreshable {
            viewModel.send(.input(.pullToRefresh))
            await waitUntilNotRefreshing()
        }
    }

    private var emptyContent: some View {
        ContentUnavailableView(
            "Không có dữ liệu",
            systemImage: "tray",
            description: Text("Scenario Empty hoặc API trả về 0 item.")
        )
        .refreshable {
            viewModel.send(.input(.pullToRefresh))
            await waitUntilNotRefreshing()
        }
    }

    private var errorContent: some View {
        ContentUnavailableView {
            Label("Lỗi tải dữ liệu", systemImage: "exclamationmark.triangle")
        } description: {
            Text(viewModel.state.errorMessage ?? "Unknown error")
        } actions: {
            Button("Thử lại") {
                viewModel.send(.input(.retry))
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func waitUntilNotRefreshing() async {
        // Keep refreshable indicator visible until Flux phase leaves `.refreshing`.
        while !Task.isCancelled {
            if viewModel.state.phase != .refreshing {
                return
            }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
    }
}

struct FeedDetailView: View {
    let item: FeedItem

    var body: some View {
        VStack(spacing: 12) {
            Text(item.title)
                .font(.title2.weight(.semibold))
            Text(item.subtitle)
                .foregroundStyle(.secondary)
            Text("ID: \(item.id)")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        FeedView()
    }
}
