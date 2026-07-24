import Foundation
import FluxSdk

typealias WizardViewModel = FluxViewModel<
    WizardState,
    WizardAction,
    WizardEvent,
    WizardStore,
    WizardReducer,
    WizardActionCreator
>
