import Foundation
import FluxSdk

final class CounterActionCreator: FluxActionCreator {
    typealias State = CounterState
    typealias Action = CounterAction
    typealias Event = CounterEvent

    required init() {}

    func handle(
        input: CounterEvent.Input,
        currentState: CounterState,
        sendAction: @escaping (CounterAction) -> Void
    ) {
        switch input {
        case .appear:
            sendAction(.setLastOp("appear"))

        case .increment:
            sendAction(.setValue(currentState.value + currentState.step))
            sendAction(.setLastOp("+\(currentState.step)"))

        case .decrement:
            sendAction(.setValue(currentState.value - currentState.step))
            sendAction(.setLastOp("-\(currentState.step)"))

        case .reset:
            sendAction(.setValue(0))
            sendAction(.setLastOp("reset"))

        case .stepChanged(let step):
            sendAction(.setStep(step))
            sendAction(.setLastOp("step=\(max(1, step))"))
        }
    }
}
