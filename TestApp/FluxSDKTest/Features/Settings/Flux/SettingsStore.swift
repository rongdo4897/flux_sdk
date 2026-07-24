import Foundation
import FluxSdk

final class SettingsStore: FluxStore {
    typealias State = SettingsState
    typealias Event = SettingsEvent

    required init() {}

    var onEvent: ((SettingsEvent.Output) -> Void)?
    private(set) var currentState = SettingsState()
    private var last: SettingsState?

    func accept(state: SettingsState) {
        let previous = last
        currentState = state
        last = state
        if previous != state {
            onEvent?(.render(state))
        }
        if state.lastAction == "reset", previous?.lastAction != "reset" {
            onEvent?(.didReset)
        }
    }
}
