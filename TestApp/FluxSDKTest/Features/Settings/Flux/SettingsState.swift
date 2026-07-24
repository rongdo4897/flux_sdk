import Foundation
import FluxSdk

enum AppTheme: String, CaseIterable, Equatable {
    case system
    case light
    case dark

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

struct SettingsState: FluxState {
    var notificationsEnabled: Bool = true
    var analyticsEnabled: Bool = false
    var theme: AppTheme = .system
    var fontScale: Int = 100
    var lastAction: String = "—"

    var summary: String {
        "noti=\(notificationsEnabled) analytics=\(analyticsEnabled) theme=\(theme.rawValue) scale=\(fontScale)%"
    }

    init() {}
}
