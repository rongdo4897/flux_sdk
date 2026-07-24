import Combine
import FluxSdk
import UIKit

final class FeedViewController: UIViewController {
    private let viewModel: FeedViewModel
    private var cancellables = Set<AnyCancellable>()

    private let statusLabel = UILabel()
    private let actionLabel = UILabel()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let refreshControl = UIRefreshControl()
    private let emptyView = UILabel()
    private let errorView = UIStackView()
    private let errorLabel = UILabel()
    private let retryButton = UIButton(type: .system)
    private let loadingView = UIActivityIndicatorView(style: .large)
    private let footerSpinner = UIActivityIndicatorView(style: .medium)

    init(viewModel: FeedViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "UIKit Feed"
        view.backgroundColor = .systemBackground
        setupNavigation()
        setupViews()
        setupLayout()
        bindViewModel()
        viewModel.send(.input(.appear))
    }

    private func setupNavigation() {
        let scenarioMenu = UIMenu(
            title: "Scenario",
            children: FeedDemoScenario.allCases.map { scenario in
                UIAction(title: scenario.title) { [weak self] _ in
                    self?.viewModel.send(.input(.changeScenario(scenario)))
                }
            }
        )
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Scenario",
            menu: scenarioMenu
        )
    }

    private func setupViews() {
        statusLabel.font = .preferredFont(forTextStyle: .subheadline)
        statusLabel.textColor = .secondaryLabel
        statusLabel.numberOfLines = 0

        actionLabel.font = .preferredFont(forTextStyle: .caption1)
        actionLabel.textColor = .tertiaryLabel
        actionLabel.numberOfLines = 0

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 56
        refreshControl.addTarget(self, action: #selector(pulledToRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl

        footerSpinner.hidesWhenStopped = true
        let footer = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 44))
        footerSpinner.translatesAutoresizingMaskIntoConstraints = false
        footer.addSubview(footerSpinner)
        NSLayoutConstraint.activate([
            footerSpinner.centerXAnchor.constraint(equalTo: footer.centerXAnchor),
            footerSpinner.centerYAnchor.constraint(equalTo: footer.centerYAnchor),
        ])
        tableView.tableFooterView = footer

        emptyView.text = "Không có dữ liệu"
        emptyView.textAlignment = .center
        emptyView.textColor = .secondaryLabel
        emptyView.isHidden = true

        errorLabel.textColor = .systemRed
        errorLabel.numberOfLines = 0
        errorLabel.textAlignment = .center

        retryButton.setTitle("Thử lại", for: .normal)
        retryButton.addTarget(self, action: #selector(tapRetry), for: .touchUpInside)

        errorView.axis = .vertical
        errorView.alignment = .center
        errorView.spacing = 12
        errorView.isHidden = true
        errorView.addArrangedSubview(errorLabel)
        errorView.addArrangedSubview(retryButton)

        loadingView.hidesWhenStopped = true

        [statusLabel, actionLabel, tableView, emptyView, errorView, loadingView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
    }

    private func setupLayout() {
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            actionLabel.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 4),
            actionLabel.leadingAnchor.constraint(equalTo: statusLabel.leadingAnchor),
            actionLabel.trailingAnchor.constraint(equalTo: statusLabel.trailingAnchor),

            tableView.topAnchor.constraint(equalTo: actionLabel.bottomAnchor, constant: 8),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyView.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            emptyView.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),

            errorView.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            errorView.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            errorView.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            errorView.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),

            loadingView.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            loadingView.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
        ])
    }

    private func bindViewModel() {
        apply(state: viewModel.state)

        viewModel.onEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] output in
                guard let self else { return }
                switch output {
                case .render(let state):
                    self.apply(state: state)
                case .showToast(let message):
                    self.presentToast(message)
                    self.viewModel.send(.input(.dismissToast))
                case .openDetail(let item):
                    self.pushDetail(item)
                    self.viewModel.send(.input(.clearSelection))
                }
            }
            .store(in: &cancellables)
    }

    private func apply(state: FeedState) {
        statusLabel.text = "\(state.scenario.title) · \(state.statusLine)"
        actionLabel.text = "Last input: \(state.lastActionLabel)"

        tableView.reloadData()

        if state.phase == .refreshing {
            if !refreshControl.isRefreshing { refreshControl.beginRefreshing() }
        } else if refreshControl.isRefreshing {
            refreshControl.endRefreshing()
        }

        if state.phase == .loadingMore {
            footerSpinner.startAnimating()
        } else {
            footerSpinner.stopAnimating()
        }

        if state.isInitialLoading {
            loadingView.startAnimating()
        } else {
            loadingView.stopAnimating()
        }

        emptyView.isHidden = !state.isEmptyContent
        errorView.isHidden = !state.showsError
        errorLabel.text = state.errorMessage
        tableView.isHidden = state.isInitialLoading || state.showsError
        if state.isEmptyContent {
            tableView.isHidden = false
        }
    }

    private func pushDetail(_ item: FeedItem) {
        let detail = FeedDetailViewController(item: item)
        navigationController?.pushViewController(detail, animated: true)
    }

    private func presentToast(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        present(alert, animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak alert] in
            alert?.dismiss(animated: true)
        }
    }

    @objc private func pulledToRefresh() {
        viewModel.send(.input(.pullToRefresh))
    }

    @objc private func tapRetry() {
        viewModel.send(.input(.retry))
    }
}

extension FeedViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.state.items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let item = viewModel.state.items[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = item.title
        config.secondaryText = item.subtitle
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = viewModel.state.items[indexPath.row]
        viewModel.send(.input(.tapItem(item.id)))
    }

    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        let threshold = max(viewModel.state.items.count - 3, 0)
        if indexPath.row >= threshold {
            viewModel.send(.input(.loadMore))
        }
    }
}

final class FeedDetailViewController: UIViewController {
    private let item: FeedItem

    init(item: FeedItem) {
        self.item = item
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = item.title
        view.backgroundColor = .systemBackground

        let label = UILabel()
        label.numberOfLines = 0
        label.textAlignment = .center
        label.text = "\(item.title)\n\n\(item.subtitle)\n\nID: \(item.id)"
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)

        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
}
