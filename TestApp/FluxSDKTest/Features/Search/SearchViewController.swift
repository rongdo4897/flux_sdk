import Combine
import FluxSdk
import UIKit

final class SearchViewController: UIViewController {
    private let viewModel: SearchViewModel
    private var cancellables = Set<AnyCancellable>()

    private let searchField = UITextField()
    private let statusLabel = UILabel()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let spinner = UIActivityIndicatorView(style: .medium)

    init(viewModel: SearchViewModel = .init(initialState: .init())) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit Search"
        view.backgroundColor = .systemBackground
        view.accessibilityIdentifier = "search.uikit.root"

        searchField.borderStyle = .roundedRect
        searchField.placeholder = "Tìm theo title / tag"
        searchField.accessibilityIdentifier = "search.uikit.query"
        searchField.addTarget(self, action: #selector(queryChanged), for: .editingChanged)
        searchField.clearButtonMode = .whileEditing

        statusLabel.font = .preferredFont(forTextStyle: .footnote)
        statusLabel.textColor = .secondaryLabel

        spinner.hidesWhenStopped = true

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.accessibilityIdentifier = "search.uikit.table"

        let header = UIStackView(arrangedSubviews: [searchField, statusLabel, spinner])
        header.axis = .vertical
        header.spacing = 8
        header.translatesAutoresizingMaskIntoConstraints = false
        tableView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(header)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        apply(viewModel.state)
        viewModel.onEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] output in
                guard let self else { return }
                switch output {
                case .render(let state):
                    self.apply(state)
                case .openResult(let item):
                    let detail = UIAlertController(title: item.title, message: item.tags.joined(separator: ", "), preferredStyle: .alert)
                    detail.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                        self.viewModel.send(.input(.clearSelection))
                    })
                    self.present(detail, animated: true)
                }
            }
            .store(in: &cancellables)

        viewModel.send(.input(.appear))
    }

    private func apply(_ state: SearchState) {
        if searchField.text != state.query { searchField.text = state.query }
        statusLabel.text = state.emptyHint
        if state.isSearching { spinner.startAnimating() } else { spinner.stopAnimating() }
        tableView.reloadData()
    }

    @objc private func queryChanged() {
        viewModel.send(.input(.queryChanged(searchField.text ?? "")))
    }
}

extension SearchViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.state.results.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let item = viewModel.state.results[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = item.title
        config.secondaryText = item.tags.joined(separator: " · ")
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        viewModel.send(.input(.tapResult(viewModel.state.results[indexPath.row].id)))
    }
}
