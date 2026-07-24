import Foundation
import FluxSdk

enum SettingsEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case toggleNotifications
        case toggleAnalytics
        case selectTheme(AppTheme)
        case fontScaleChanged(Int)
        case reset
    }

    enum Output {
        case render(SettingsState)
        case didReset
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
