import Foundation
import FluxSdk

struct CounterReducer: FluxReducer {
    typealias State = CounterState
    typealias Action = CounterAction

    init() {}

    func reduce(action: CounterAction, state: inout CounterState) {
        switch action {
        case .setValue(let value):
            state.value = value
        case .setStep(let step):
            state.step = max(1, step)
        case .setLastOp(let op):
            state.lastOp = op
        }
    }
}
