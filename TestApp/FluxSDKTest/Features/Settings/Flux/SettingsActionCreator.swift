import Foundation
import FluxSdk

final class SettingsActionCreator: FluxActionCreator {
    typealias State = SettingsState
    typealias Action = SettingsAction
    typealias Event = SettingsEvent

    required init() {}

    func handle(
        input: SettingsEvent.Input,
        currentState: SettingsState,
        sendAction: @escaping (SettingsAction) -> Void
    ) {
        switch input {
        case .appear:
            sendAction(.setLastAction("appear"))

        case .toggleNotifications:
            sendAction(.setNotifications(!currentState.notificationsEnabled))
            sendAction(.setLastAction("toggleNotifications"))

        case .toggleAnalytics:
            sendAction(.setAnalytics(!currentState.analyticsEnabled))
            sendAction(.setLastAction("toggleAnalytics"))

        case .selectTheme(let theme):
            sendAction(.setTheme(theme))
            sendAction(.setLastAction("theme=\(theme.rawValue)"))

        case .fontScaleChanged(let scale):
            sendAction(.setFontScale(scale))
            sendAction(.setLastAction("fontScale=\(scale)"))

        case .reset:
            sendAction(.resetAll)
        }
    }
}
