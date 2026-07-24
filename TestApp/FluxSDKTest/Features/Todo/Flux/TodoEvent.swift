import Foundation
import FluxSdk

enum TodoEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case draftChanged(String)
        case add
        case toggle(String)
        case delete(String)
        case clearCompleted
        case setFilter(TodoFilter)
        case dismissMessage
    }

    enum Output {
        case render(TodoState)
        case didAdd(TodoItem)
        case didClearCompleted(Int)
    }

    var asInput: Input? {
        if case let .input(v) = self { return v }
        return nil
    }

    var asOutput: Output? {
        if case let .output(v) = self { return v }
        return nil
    }
}
