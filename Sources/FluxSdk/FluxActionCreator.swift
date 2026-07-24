import Foundation

/// Transforms Input Events into Actions, and is the only place where side effects are allowed in the Flux architecture.
public protocol FluxActionCreator: AnyObject, FluxConstructible {
    associatedtype State: FluxState
    associatedtype Action: FluxAction
    associatedtype Event: FluxEvent
    
    /// Handle input → actions via `sendAction`.
    ///
    /// - `currentState` is a snapshot at the start of this `handle` call.
    /// - `sendAction` is applied on the view model’s serial flux queue; when already on that
    ///   queue it runs synchronously so consecutive `sendAction` calls compose in order.
    /// - Inject dependencies through `FluxViewModel(initialState:store:reducer:actionCreator:)`
    ///   instead of singletons when possible.
    func handle(input: Event.Input, currentState: State, sendAction: @escaping (Action) -> Void)
}
