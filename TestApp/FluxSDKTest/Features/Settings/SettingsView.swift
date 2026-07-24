import FluxSdk
import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel
    @State private var resetToast = false

    init(viewModel: @autoclosure @escaping () -> SettingsViewModel = .init(initialState: .init())) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        Form {
            Section("Toggles") {
                Toggle("Notifications", isOn: notiBinding)
                    .accessibilityIdentifier("settings.swiftui.notifications")
                Toggle("Analytics", isOn: analyticsBinding)
                    .accessibilityIdentifier("settings.swiftui.analytics")
            }
            Section("Theme") {
                Picker("Theme", selection: themeBinding) {
                    ForEach(AppTheme.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            Section("Font scale \(viewModel.state.fontScale)%") {
                Slider(
                    value: scaleBinding,
                    in: 75...150,
                    step: 1
                )
                .accessibilityIdentifier("settings.swiftui.scale")
            }
            Section {
                Text(viewModel.state.summary).font(.footnote)
                Text("Last: \(viewModel.state.lastAction)").font(.caption).foregroundStyle(.secondary)
                Button("Reset", role: .destructive) { viewModel.send(.input(.reset)) }
                    .accessibilityIdentifier("settings.swiftui.reset")
            }
        }
        .navigationTitle("SwiftUI Settings")
        .onAppear { viewModel.send(.input(.appear)) }
        .onReceive(viewModel.onEvent) { output in
            if case .didReset = output { resetToast = true }
        }
        .alert("Reset", isPresented: $resetToast) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Settings đã về mặc định.")
        }
    }

    private var notiBinding: Binding<Bool> {
        Binding(
            get: { viewModel.state.notificationsEnabled },
            set: { _ in viewModel.send(.input(.toggleNotifications)) }
        )
    }

    private var analyticsBinding: Binding<Bool> {
        Binding(
            get: { viewModel.state.analyticsEnabled },
            set: { _ in viewModel.send(.input(.toggleAnalytics)) }
        )
    }

    private var themeBinding: Binding<AppTheme> {
        Binding(
            get: { viewModel.state.theme },
            set: { viewModel.send(.input(.selectTheme($0))) }
        )
    }

    private var scaleBinding: Binding<Double> {
        Binding(
            get: { Double(viewModel.state.fontScale) },
            set: { viewModel.send(.input(.fontScaleChanged(Int($0)))) }
        )
    }
}
