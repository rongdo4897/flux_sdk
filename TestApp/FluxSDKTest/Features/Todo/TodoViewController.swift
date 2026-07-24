import Combine
import FluxSdk
import UIKit

final class TodoViewController: UIViewController {
    private let viewModel: TodoViewModel
    private var cancellables = Set<AnyCancellable>()

    private let draftField = UITextField()
    private let addButton = UIButton(type: .system)
    private let filterControl = UISegmentedControl(items: TodoFilter.allCases.map(\.title))
    private let messageLabel = UILabel()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let clearButton = UIButton(type: .system)

    init(viewModel: TodoViewModel = .init(initialState: .init())) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit Todo"
        view.backgroundColor = .systemBackground
        view.accessibilityIdentifier = "todo.uikit.root"

        draftField.borderStyle = .roundedRect
        draftField.placeholder = "Việc mới"
        draftField.accessibilityIdentifier = "todo.uikit.draft"
        draftField.addTarget(self, action: #selector(draftChanged), for: .editingChanged)

        addButton.setTitle("Thêm", for: .normal)
        addButton.accessibilityIdentifier = "todo.uikit.add"
        addButton.addTarget(self, action: #selector(tapAdd), for: .touchUpInside)

        filterControl.selectedSegmentIndex = 0
        filterControl.addTarget(self, action: #selector(filterChanged), for: .valueChanged)
        filterControl.accessibilityIdentifier = "todo.uikit.filter"

        clearButton.setTitle("Xóa Done", for: .normal)
        clearButton.accessibilityIdentifier = "todo.uikit.clear"
        clearButton.addTarget(self, action: #selector(tapClear), for: .touchUpInside)

        messageLabel.font = .preferredFont(forTextStyle: .footnote)
        messageLabel.textColor = .secondaryLabel
        messageLabel.numberOfLines = 0
        messageLabel.accessibilityIdentifier = "todo.uikit.message"

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.accessibilityIdentifier = "todo.uikit.table"

        let top = UIStackView(arrangedSubviews: [draftField, addButton])
        top.axis = .horizontal
        top.spacing = 8
        draftField.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let stack = UIStackView(arrangedSubviews: [top, filterControl, clearButton, messageLabel])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tableView.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        apply(viewModel.state)
        viewModel.onEvent.receive(on: DispatchQueue.main).sink { [weak self] output in
            if case .render(let state) = output { self?.apply(state) }
        }.store(in: &cancellables)
        viewModel.send(.input(.appear))
    }

    private func apply(_ state: TodoState) {
        if draftField.text != state.draft { draftField.text = state.draft }
        addButton.isEnabled = state.canAdd
        filterControl.selectedSegmentIndex = TodoFilter.allCases.firstIndex(of: state.filter) ?? 0
        messageLabel.text = state.lastMessage
        tableView.reloadData()
    }

    @objc private func draftChanged() { viewModel.send(.input(.draftChanged(draftField.text ?? ""))) }
    @objc private func tapAdd() { viewModel.send(.input(.add)) }
    @objc private func tapClear() { viewModel.send(.input(.clearCompleted)) }
    @objc private func filterChanged() {
        let filter = TodoFilter.allCases[filterControl.selectedSegmentIndex]
        viewModel.send(.input(.setFilter(filter)))
    }
}

extension TodoViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.state.visibleItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let item = viewModel.state.visibleItems[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = item.title
        config.secondaryText = item.isDone ? "Done" : "Active"
        cell.contentConfiguration = config
        cell.accessoryType = item.isDone ? .checkmark : .none
        cell.accessibilityIdentifier = "todo.uikit.row.\(item.id)"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        viewModel.send(.input(.toggle(viewModel.state.visibleItems[indexPath.row].id)))
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let id = viewModel.state.visibleItems[indexPath.row].id
        let delete = UIContextualAction(style: .destructive, title: "Xóa") { [weak self] _, _, done in
            self?.viewModel.send(.input(.delete(id)))
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [delete])
    }
}
