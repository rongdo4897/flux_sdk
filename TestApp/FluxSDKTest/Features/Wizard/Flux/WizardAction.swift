import Foundation
import FluxSdk

enum WizardAction: FluxAction {
    case setStep(Int)
    case setName(String)
    case setEmail(String)
    case setAcceptedTerms(Bool)
    case setFinished(Bool)
    case setError(String?)
}
