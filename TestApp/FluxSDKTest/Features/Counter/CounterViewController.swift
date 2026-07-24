import Combine
import FluxSdk
import UIKit

final class CounterViewController: UIViewController {
    private let viewModel: CounterViewModel
    private var cancellables = Set<AnyCancellable>()

    private let valueLabel = UILabel()
    private let opLabel = UILabel()
    private let stepControl = UISegmentedControl(items: ["1", "5", "10"])

    init(viewModel: CounterViewModel = .init(initialState: .init())) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit Counter"
        view.backgroundColor = .systemBackground
        view.accessibilityIdentifier = "counter.uikit.root"

        valueLabel.font = .monospacedDigitSystemFont(ofSize: 48, weight: .bold)
        valueLabel.textAlignment = .center
        valueLabel.accessibilityIdentifier = "counter.uikit.value"

        opLabel.font = .preferredFont(forTextStyle: .footnote)
        opLabel.textColor = .secondaryLabel
        opLabel.textAlignment = .center

        stepControl.selectedSegmentIndex = 0
        stepControl.addTarget(self, action: #selector(stepChanged), for: .valueChanged)

        let inc = UIButton(type: .system, primaryAction: UIAction(title: "+") { [weak self] _ in
            self?.viewModel.send(.input(.increment))
        })
        inc.accessibilityIdentifier = "counter.uikit.increment"

        let dec = UIButton(type: .system, primaryAction: UIAction(title: "−") { [weak self] _ in
            self?.viewModel.send(.input(.decrement))
        })
        dec.accessibilityIdentifier = "counter.uikit.decrement"

        let reset = UIButton(type: .system, primaryAction: UIAction(title: "Reset") { [weak self] _ in
            self?.viewModel.send(.input(.reset))
        })

        let row = UIStackView(arrangedSubviews: [dec, inc, reset])
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 12

        let stack = UIStackView(arrangedSubviews: [valueLabel, opLabel, stepControl, row])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])

        apply(viewModel.state)
        viewModel.onEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] output in
                switch output {
                case .render(let state):
                    self?.apply(state)
                case .didHitLimit(let value):
                    let alert = UIAlertController(
                        title: "Giới hạn",
                        message: "Đã chạm |value| ≥ 10 (hiện \(value))",
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self?.present(alert, animated: true)
                }
            }
            .store(in: &cancellables)

        viewModel.send(.input(.appear))
    }

    private func apply(_ state: CounterState) {
        valueLabel.text = "\(state.value)"
        opLabel.text = "Last: \(state.lastOp) · step \(state.step)"
        let idx = [1, 5, 10].firstIndex(of: state.step) ?? 0
        stepControl.selectedSegmentIndex = idx
    }

    @objc private func stepChanged() {
        let steps = [1, 5, 10]
        let step = steps[stepControl.selectedSegmentIndex]
        viewModel.send(.input(.stepChanged(step)))
    }
}
