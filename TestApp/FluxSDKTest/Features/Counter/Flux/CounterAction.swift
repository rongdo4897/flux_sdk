import Foundation
import FluxSdk

enum CounterAction: FluxAction {
    case setValue(Int)
    case setStep(Int)
    case setLastOp(String)
}
