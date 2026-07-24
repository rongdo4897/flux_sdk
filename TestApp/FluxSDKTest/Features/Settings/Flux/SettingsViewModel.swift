import Foundation
import FluxSdk

typealias SettingsViewModel = FluxViewModel<
    SettingsState,
    SettingsAction,
    SettingsEvent,
    SettingsStore,
    SettingsReducer,
    SettingsActionCreator
>
