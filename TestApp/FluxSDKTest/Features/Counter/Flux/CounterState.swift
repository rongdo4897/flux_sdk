import Foundation
import FluxSdk

struct CounterState: FluxState {
    var value: Int = 0
    var step: Int = 1
    var lastOp: String = "—"

    init() {}
}
