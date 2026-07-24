import Foundation
import FluxSdk

struct TodoReducer: FluxReducer {
    typealias State = TodoState
    typealias Action = TodoAction

    init() {}

    func reduce(action: TodoAction, state: inout TodoState) {
        switch action {
        case .setDraft(let text):
            state.draft = text
        case .setFilter(let filter):
            state.filter = filter
        case .setItems(let items):
            state.items = items
        case .setMessage(let message):
            state.lastMessage = message
        }
    }
}
