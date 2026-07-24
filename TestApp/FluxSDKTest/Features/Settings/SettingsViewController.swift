import Combine
import FluxSdk
import UIKit

final class SettingsViewController: UIViewController {
    private let viewModel: SettingsViewModel
    private var cancellables = Set<AnyCancellable>()

    private let notiSwitch = UISwitch()
    private let analyticsSwitch = UISwitch()
    private let themeControl = UISegmentedControl(items: AppTheme.allCases.map(\.title))
    private let scaleSlider = UISlider()
    private let summaryLabel = UILabel()
    private let resetButton = UIButton(type: .system)

    init(viewModel: SettingsViewModel = .init(initialState: .init())) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit Settings"
        view.backgroundColor = .systemBackground
        view.accessibilityIdentifier = "settings.uikit.root"

        notiSwitch.accessibilityIdentifier = "settings.uikit.notifications"
        notiSwitch.addTarget(self, action: #selector(toggleNoti), for: .valueChanged)
        analyticsSwitch.accessibilityIdentifier = "settings.uikit.analytics"
        analyticsSwitch.addTarget(self, action: #selector(toggleAnalytics), for: .valueChanged)

        themeControl.selectedSegmentIndex = 0
        themeControl.accessibilityIdentifier = "settings.uikit.theme"
        themeControl.addTarget(self, action: #selector(themeChanged), for: .valueChanged)

        scaleSlider.minimumValue = 75
        scaleSlider.maximumValue = 150
        scaleSlider.accessibilityIdentifier = "settings.uikit.scale"
        scaleSlider.addTarget(self, action: #selector(scaleChanged), for: .valueChanged)

        summaryLabel.numberOfLines = 0
        summaryLabel.font = .preferredFont(forTextStyle: .footnote)
        summaryLabel.accessibilityIdentifier = "settings.uikit.summary"

        resetButton.setTitle("Reset", for: .normal)
        resetButton.accessibilityIdentifier = "settings.uikit.reset"
        resetButton.addTarget(self, action: #selector(tapReset), for: .touchUpInside)

        func row(_ title: String, _ control: UIView) -> UIStackView {
            let label = UILabel()
            label.text = title
            let stack = UIStackView(arrangedSubviews: [label, control])
            stack.axis = .horizontal
            stack.distribution = .equalSpacing
            return stack
        }

        let stack = UIStackView(arrangedSubviews: [
            row("Notifications", notiSwitch),
            row("Analytics", analyticsSwitch),
            themeControl,
            scaleSlider,
            summaryLabel,
            resetButton,
        ])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])

        apply(viewModel.state)
        viewModel.onEvent.receive(on: DispatchQueue.main).sink { [weak self] output in
            switch output {
            case .render(let state): self?.apply(state)
            case .didReset: self?.summaryLabel.text = "Đã reset · \(self?.viewModel.state.summary ?? "")"
            }
        }.store(in: &cancellables)
        viewModel.send(.input(.appear))
    }

    private func apply(_ state: SettingsState) {
        notiSwitch.isOn = state.notificationsEnabled
        analyticsSwitch.isOn = state.analyticsEnabled
        themeControl.selectedSegmentIndex = AppTheme.allCases.firstIndex(of: state.theme) ?? 0
        scaleSlider.value = Float(state.fontScale)
        summaryLabel.text = "\(state.summary)\nLast: \(state.lastAction)"
    }

    @objc private func toggleNoti() { viewModel.send(.input(.toggleNotifications)) }
    @objc private func toggleAnalytics() { viewModel.send(.input(.toggleAnalytics)) }
    @objc private func themeChanged() {
        viewModel.send(.input(.selectTheme(AppTheme.allCases[themeControl.selectedSegmentIndex])))
    }
    @objc private func scaleChanged() {
        viewModel.send(.input(.fontScaleChanged(Int(scaleSlider.value.rounded()))))
    }
    @objc private func tapReset() { viewModel.send(.input(.reset)) }
}
