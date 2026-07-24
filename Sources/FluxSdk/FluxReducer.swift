import Foundation

public protocol FluxReducer: FluxConstructible {
    associatedtype State: FluxState
    associatedtype Action: FluxAction

    /// Mutate state in-place
    func reduce(action: Action, state: inout State)
}

public extension FluxReducer {
    /// Backward-compatible helper: action + currentState -> newState
    func reduce(action: Action, currentState: State) -> State {
        var s = currentState
        reduce(action: action, state: &s)
        return s
    }
}
