import Foundation
import FluxSdk

enum WizardEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case nameChanged(String)
        case emailChanged(String)
        case toggleTerms
        case next
        case back
        case skip
        case finish
        case restart
    }

    enum Output {
        case render(WizardState)
        case completed(name: String, email: String)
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
