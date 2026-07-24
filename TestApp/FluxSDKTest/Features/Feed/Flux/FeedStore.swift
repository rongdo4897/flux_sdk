import Foundation
import FluxSdk

final class FeedStore: FluxStore {
    typealias State = FeedState
    typealias Event = FeedEvent

    required init() {}

    var onEvent: ((FeedEvent.Output) -> Void)?
    private(set) var currentState: FeedState = .init()

    private var lastItemIDs: [String] = []
    private var lastPhase: FeedLoadPhase = .idle
    private var lastError: String?
    private var lastStatus: String = ""
    private var lastToast: String?
    private var lastSelectedID: String?

    func accept(state: FeedState) {
        let previous = currentState
        currentState = state

        let itemIDs = state.items.map(\.id)
        let itemsChanged = itemIDs != lastItemIDs
        let phaseChanged = state.phase != lastPhase
        let errorChanged = state.errorMessage != lastError
        let statusChanged = state.statusLine != lastStatus
        let toastChanged = state.toastMessage != lastToast
        let selectionChanged = state.selectedItem?.id != lastSelectedID

        lastItemIDs = itemIDs
        lastPhase = state.phase
        lastError = state.errorMessage
        lastStatus = state.statusLine
        lastToast = state.toastMessage
        lastSelectedID = state.selectedItem?.id

        if itemsChanged || phaseChanged || errorChanged || statusChanged || toastChanged || selectionChanged
            || previous.scenario != state.scenario || previous.hasMore != state.hasMore {
            onEvent?(.render(state))
        }

        if let toast = state.toastMessage, toastChanged {
            onEvent?(.showToast(toast))
        }

        if let item = state.selectedItem, selectionChanged {
            onEvent?(.openDetail(item))
        }
    }
}
