import Foundation
import FluxSdk

final class WizardStore: FluxStore {
    typealias State = WizardState
    typealias Event = WizardEvent

    required init() {}

    var onEvent: ((WizardEvent.Output) -> Void)?
    private(set) var currentState = WizardState()
    private var last: WizardState?

    func accept(state: WizardState) {
        let previous = last
        currentState = state
        last = state
        if previous != state {
            onEvent?(.render(state))
        }
        if state.isFinished, previous?.isFinished != true {
            onEvent?(.completed(name: state.name, email: state.email))
        }
    }
}
