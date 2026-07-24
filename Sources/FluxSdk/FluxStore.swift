import Foundation

/// FluxStore owns the current State and receives updated State from the Reducer.
/// It maps State changes into Output Events and emits them to the ViewModel.
///
/// Call `onEvent` from `accept` only for **outputs** (navigation, toast, reload, …).
/// `FluxViewModel` syncs `@Published state` once after `accept` and flushes those outputs
/// on the main queue in the same turn — do not rely on the view model re-publishing from `onEvent`.
public protocol FluxStore: AnyObject, FluxConstructible {
    associatedtype State: FluxState
    associatedtype Event: FluxEvent
    
    var currentState: State { get }
    var onEvent: ((Event.Output) -> Void)? { get set }

    /// Reducer -> Store. Invoke `onEvent` here when an output should reach the UI.
    func accept(state: State)
}
