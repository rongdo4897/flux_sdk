import Foundation
import FluxSdk

enum SettingsAction: FluxAction {
    case setNotifications(Bool)
    case setAnalytics(Bool)
    case setTheme(AppTheme)
    case setFontScale(Int)
    case setLastAction(String)
    case resetAll
}
