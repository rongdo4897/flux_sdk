import Foundation
import FluxSdk

typealias TodoViewModel = FluxViewModel<
    TodoState,
    TodoAction,
    TodoEvent,
    TodoStore,
    TodoReducer,
    TodoActionCreator
>
