import Foundation
import FluxSdk

final class TodoStore: FluxStore {
    typealias State = TodoState
    typealias Event = TodoEvent

    required init() {}

    var onEvent: ((TodoEvent.Output) -> Void)?
    private(set) var currentState = TodoState()
    private var last: TodoState?
    private var lastItemIDs: [String] = []

    func accept(state: TodoState) {
        let previous = last
        let previousIDs = lastItemIDs
        currentState = state
        last = state
        lastItemIDs = state.items.map(\.id)

        if previous != state {
            onEvent?(.render(state))
        }

        if state.items.count == previousIDs.count + 1,
           let added = state.items.last,
           !previousIDs.contains(added.id) {
            onEvent?(.didAdd(added))
        }

        if let message = state.lastMessage,
           message.hasPrefix("Cleared "),
           message != previous?.lastMessage,
           let count = Int(message.replacingOccurrences(of: "Cleared ", with: "").replacingOccurrences(of: " items", with: "")) {
            onEvent?(.didClearCompleted(count))
        }
    }
}
