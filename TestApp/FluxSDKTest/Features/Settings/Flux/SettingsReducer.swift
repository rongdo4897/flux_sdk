import Foundation
import FluxSdk

struct SettingsReducer: FluxReducer {
    typealias State = SettingsState
    typealias Action = SettingsAction

    init() {}

    func reduce(action: SettingsAction, state: inout SettingsState) {
        switch action {
        case .setNotifications(let value):
            state.notificationsEnabled = value
        case .setAnalytics(let value):
            state.analyticsEnabled = value
        case .setTheme(let theme):
            state.theme = theme
        case .setFontScale(let scale):
            state.fontScale = min(150, max(75, scale))
        case .setLastAction(let label):
            state.lastAction = label
        case .resetAll:
            state = SettingsState()
            state.lastAction = "reset"
        }
    }
}
