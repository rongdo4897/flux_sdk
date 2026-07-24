import Foundation
import FluxSdk

enum CounterEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case increment
        case decrement
        case reset
        case stepChanged(Int)
    }

    enum Output {
        case render(CounterState)
        case didHitLimit(Int)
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
