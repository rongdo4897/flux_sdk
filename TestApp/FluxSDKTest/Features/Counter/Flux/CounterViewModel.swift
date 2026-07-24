import Foundation
import FluxSdk

typealias CounterViewModel = FluxViewModel<
    CounterState,
    CounterAction,
    CounterEvent,
    CounterStore,
    CounterReducer,
    CounterActionCreator
>
