import SwiftUI
import UIKit

/// Home catalog — grouped Flux demos for UIKit + SwiftUI.
final class CatalogViewController: UIViewController {
    private enum Section: Int, CaseIterable {
        case feed, counter, form, login, search, todo, settings, wizard

        var title: String {
            switch self {
            case .feed: return "Feed — load / refresh / load more"
            case .counter: return "Counter — sync + limit output"
            case .form: return "Form — validation / submit"
            case .login: return "Login — auth + multi output"
            case .search: return "Search — filter / tap"
            case .todo: return "Todo — CRUD / filter"
            case .settings: return "Settings — toggles / theme / reset"
            case .wizard: return "Wizard — multi-step validation"
            }
        }

        var footer: String? {
            switch self {
            case .feed: return "Scenario: Normal / Empty / Load error / Load-more error."
            case .counter: return "|value| ≥ 10 → didHitLimit."
            case .form: return "Submit cần title."
            case .login: return "Password: secret (≥ 4)."
            case .search: return "Lọc title/tag."
            case .todo: return "Add / toggle / delete / clear done / filter."
            case .settings: return "Notifications, analytics, theme, font scale, reset."
            case .wizard: return "Name → Email (skip) → Terms → Finish."
            }
        }
    }

    private enum Demo: String, CaseIterable {
        case feedUIKit, feedSwiftUI
        case counterUIKit, counterSwiftUI
        case formUIKit, formSwiftUI
        case loginUIKit, loginSwiftUI
        case searchUIKit, searchSwiftUI
        case todoUIKit, todoSwiftUI
        case settingsUIKit, settingsSwiftUI
        case wizardUIKit, wizardSwiftUI

        var title: String {
            switch self {
            case .feedUIKit: return "UIKit Feed"
            case .feedSwiftUI: return "SwiftUI Feed"
            case .counterUIKit: return "UIKit Counter"
            case .counterSwiftUI: return "SwiftUI Counter"
            case .formUIKit: return "UIKit Form"
            case .formSwiftUI: return "SwiftUI Form"
            case .loginUIKit: return "UIKit Login"
            case .loginSwiftUI: return "SwiftUI Login"
            case .searchUIKit: return "UIKit Search"
            case .searchSwiftUI: return "SwiftUI Search"
            case .todoUIKit: return "UIKit Todo"
            case .todoSwiftUI: return "SwiftUI Todo"
            case .settingsUIKit: return "UIKit Settings"
            case .settingsSwiftUI: return "SwiftUI Settings"
            case .wizardUIKit: return "UIKit Wizard"
            case .wizardSwiftUI: return "SwiftUI Wizard"
            }
        }

        var subtitle: String {
            switch self {
            case .feedUIKit: return "Table + refresh + loadMore"
            case .feedSwiftUI: return "List + refreshable"
            case .counterUIKit: return "Step + limit alert"
            case .counterSwiftUI: return "@Published + alert"
            case .formUIKit: return "Validate + async submit"
            case .formSwiftUI: return "Form bind"
            case .loginUIKit: return "Toast + navigateHome"
            case .loginSwiftUI: return "Multi output"
            case .searchUIKit: return "Async filter"
            case .searchSwiftUI: return "openResult"
            case .todoUIKit: return "CRUD table"
            case .todoSwiftUI: return "List + filter"
            case .settingsUIKit: return "Switch + slider"
            case .settingsSwiftUI: return "Toggle + reset output"
            case .wizardUIKit: return "Steps + skip/finish"
            case .wizardSwiftUI: return "Validation flow"
            }
        }

        var section: Section {
            switch self {
            case .feedUIKit, .feedSwiftUI: return .feed
            case .counterUIKit, .counterSwiftUI: return .counter
            case .formUIKit, .formSwiftUI: return .form
            case .loginUIKit, .loginSwiftUI: return .login
            case .searchUIKit, .searchSwiftUI: return .search
            case .todoUIKit, .todoSwiftUI: return .todo
            case .settingsUIKit, .settingsSwiftUI: return .settings
            case .wizardUIKit, .wizardSwiftUI: return .wizard
            }
        }
    }

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "FluxSDK Test"
        view.backgroundColor = .systemBackground
        navigationController?.navigationBar.prefersLargeTitles = true
        view.accessibilityIdentifier = "catalog.root"
        tableView.accessibilityIdentifier = "catalog.table"

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func demos(in section: Section) -> [Demo] {
        Demo.allCases.filter { $0.section == section }
    }

    private func open(_ demo: Demo) {
        switch demo {
        case .feedUIKit: push(FeedViewController(viewModel: .init(initialState: .init())))
        case .feedSwiftUI: push(SwiftUIFeatureHostController { FeedView() })
        case .counterUIKit: push(CounterViewController())
        case .counterSwiftUI: push(SwiftUIFeatureHostController { CounterView() })
        case .formUIKit: push(FormViewController())
        case .formSwiftUI: push(SwiftUIFeatureHostController { FormView() })
        case .loginUIKit: push(LoginViewController())
        case .loginSwiftUI: push(SwiftUIFeatureHostController { LoginView() })
        case .searchUIKit: push(SearchViewController())
        case .searchSwiftUI: push(SwiftUIFeatureHostController { SearchView() })
        case .todoUIKit: push(TodoViewController())
        case .todoSwiftUI: push(SwiftUIFeatureHostController { TodoView() })
        case .settingsUIKit: push(SettingsViewController())
        case .settingsSwiftUI: push(SwiftUIFeatureHostController { SettingsView() })
        case .wizardUIKit: push(WizardViewController())
        case .wizardSwiftUI: push(SwiftUIFeatureHostController { WizardView() })
        }
    }

    private func push(_ vc: UIViewController) {
        navigationController?.pushViewController(vc, animated: true)
    }
}

extension CatalogViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { Section.allCases.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        demos(in: Section.allCases[section]).count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        Section.allCases[section].title
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        Section.allCases[section].footer
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let demo = demos(in: Section.allCases[indexPath.section])[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = demo.title
        config.secondaryText = demo.subtitle
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        cell.accessibilityIdentifier = "catalog.row.\(demo.rawValue)"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        open(demos(in: Section.allCases[indexPath.section])[indexPath.row])
    }
}
