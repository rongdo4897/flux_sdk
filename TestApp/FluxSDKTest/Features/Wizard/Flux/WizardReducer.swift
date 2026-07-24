import Foundation
import FluxSdk

struct WizardReducer: FluxReducer {
    typealias State = WizardState
    typealias Action = WizardAction

    init() {}

    func reduce(action: WizardAction, state: inout WizardState) {
        switch action {
        case .setStep(let step):
            state.stepIndex = max(0, min(step, state.stepCount - 1))
        case .setName(let name):
            state.name = name
            state.errorMessage = nil
        case .setEmail(let email):
            state.email = email
            state.errorMessage = nil
        case .setAcceptedTerms(let accepted):
            state.acceptedTerms = accepted
            state.errorMessage = nil
        case .setFinished(let finished):
            state.isFinished = finished
        case .setError(let message):
            state.errorMessage = message
        }
    }
}
