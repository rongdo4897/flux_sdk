import Foundation
import FluxSdk

final class CounterStore: FluxStore {
    typealias State = CounterState
    typealias Event = CounterEvent

    required init() {}

    var onEvent: ((CounterEvent.Output) -> Void)?
    private(set) var currentState = CounterState()
    private var lastValue: Int?
    private var lastStep: Int?
    private var lastOp: String?

    func accept(state: CounterState) {
        let valueChanged = state.value != lastValue
        let stepChanged = state.step != lastStep
        let opChanged = state.lastOp != lastOp
        currentState = state
        lastValue = state.value
        lastStep = state.step
        lastOp = state.lastOp

        if valueChanged || stepChanged || opChanged {
            onEvent?(.render(state))
        }
        if valueChanged, abs(state.value) >= 10 {
            onEvent?(.didHitLimit(state.value))
        }
    }
}
