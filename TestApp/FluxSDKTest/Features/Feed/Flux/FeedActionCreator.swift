import Foundation
import FluxSdk

final class FeedActionCreator: FluxActionCreator {
    typealias State = FeedState
    typealias Action = FeedAction
    typealias Event = FeedEvent

    private let repository: FeedServing
    private var requestToken = 0

    required convenience init() {
        self.init(repository: FeedMockRepository.shared)
    }

    init(repository: FeedServing) {
        self.repository = repository
    }

    func handle(
        input: FeedEvent.Input,
        currentState: FeedState,
        sendAction: @escaping (FeedAction) -> Void
    ) {
        switch input {
        case .appear:
            guard currentState.items.isEmpty, currentState.phase == .idle else { return }
            sendAction(.setLastAction("appear → load"))
            load(page: 1, replace: true, phase: .loading, sendAction: sendAction)

        case .pullToRefresh:
            sendAction(.setLastAction("pullToRefresh"))
            sendAction(.clearError)
            load(page: 1, replace: true, phase: .refreshing, sendAction: sendAction)

        case .loadMore:
            guard currentState.hasMore,
                  currentState.phase == .idle,
                  currentState.errorMessage == nil
            else { return }
            sendAction(.setLastAction("loadMore → page \(currentState.page + 1)"))
            load(page: currentState.page + 1, replace: false, phase: .loadingMore, sendAction: sendAction)

        case .retry:
            sendAction(.setLastAction("retry"))
            sendAction(.clearError)
            if currentState.items.isEmpty {
                load(page: 1, replace: true, phase: .loading, sendAction: sendAction)
            } else {
                load(page: currentState.page + 1, replace: false, phase: .loadingMore, sendAction: sendAction)
            }

        case .tapItem(let id):
            guard let item = currentState.items.first(where: { $0.id == id }) else { return }
            sendAction(.setLastAction("tapItem \(id)"))
            sendAction(.selectItem(item))
            sendAction(.showToast("Đã chọn: \(item.title)"))

        case .clearSelection:
            sendAction(.selectItem(nil))

        case .changeScenario(let scenario):
            repository.scenario = scenario
            requestToken += 1
            sendAction(.setScenario(scenario))
            sendAction(.setLastAction("scenario → \(scenario.rawValue)"))
            sendAction(.clearError)
            sendAction(.selectItem(nil))
            sendAction(.showToast(nil))
            load(page: 1, replace: true, phase: .loading, sendAction: sendAction)

        case .dismissToast:
            sendAction(.showToast(nil))
        }
    }

    private func load(
        page: Int,
        replace: Bool,
        phase: FeedLoadPhase,
        sendAction: @escaping (FeedAction) -> Void
    ) {
        requestToken += 1
        let token = requestToken
        sendAction(.setPhase(phase))
        sendAction(.setStatus(status(for: phase, page: page)))

        repository.fetch(page: page) { [weak self] result in
            guard let self, token == self.requestToken else { return }
            switch result {
            case .success(let pageResult):
                sendAction(
                    .loadSucceeded(
                        items: pageResult.items,
                        page: pageResult.page,
                        hasMore: pageResult.hasMore,
                        replace: replace
                    )
                )
            case .failure(let error):
                sendAction(.loadFailed(error.localizedDescription))
            }
        }
    }

    private func status(for phase: FeedLoadPhase, page: Int) -> String {
        switch phase {
        case .idle: return "Sẵn sàng"
        case .loading: return "Đang tải trang \(page)…"
        case .refreshing: return "Đang làm mới…"
        case .loadingMore: return "Đang tải thêm trang \(page)…"
        }
    }
}
