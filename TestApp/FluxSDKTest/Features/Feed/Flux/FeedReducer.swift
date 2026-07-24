import Foundation
import FluxSdk

struct FeedReducer: FluxReducer {
    typealias State = FeedState
    typealias Action = FeedAction

    init() {}

    func reduce(action: FeedAction, state: inout FeedState) {
        switch action {
        case .setScenario(let scenario):
            state.scenario = scenario

        case .setPhase(let phase):
            state.phase = phase

        case .setLastAction(let label):
            state.lastActionLabel = label

        case .setStatus(let line):
            state.statusLine = line

        case let .loadSucceeded(items, page, hasMore, replace):
            state.phase = .idle
            state.errorMessage = nil
            state.page = page
            state.hasMore = hasMore
            if replace {
                state.items = items
            } else {
                let existing = Set(state.items.map(\.id))
                state.items.append(contentsOf: items.filter { !existing.contains($0.id) })
            }
            if state.items.isEmpty {
                state.statusLine = "Empty — 0 item"
            } else {
                state.statusLine = "\(state.items.count) item · page \(page)\(hasMore ? " · còn tiếp" : " · hết")"
            }

        case .loadFailed(let message):
            state.phase = .idle
            state.errorMessage = message
            state.statusLine = "Lỗi: \(message)"

        case .clearError:
            state.errorMessage = nil

        case .selectItem(let item):
            state.selectedItem = item

        case .showToast(let message):
            state.toastMessage = message
        }
    }
}
