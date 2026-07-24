# Designing UIKit screens with FluxSdk

Guide and **template** for UIKit screens using **FluxSdk**: a `UIViewController` owns a `FluxViewModel`, subscribes to `onEvent`, calls `send`, and updates UI on the **main** queue.

Runnable reference: [TestApp/](TestApp/) (`*ViewController.swift` for Feed, Counter, Form, Login, Search, Todo, Settings, Wizard).

---

## 1. Principles

| Principle | Detail |
|-----------|--------|
| **VC has no business logic** | Layout, target/action, binding; logic lives in ActionCreator / Reducer / Store. |
| **Send input** | `viewModel.send(.input(...))` from actions, `viewDidLoad`, delegates, … |
| **Receive changes** | `onEvent` → `.render` / one-shots; **and** `apply(viewModel.state)` when binding. |
| **Main thread** | All UIKit updates on main; prefer `.receive(on: DispatchQueue.main)`. |
| **Subscriptions** | Keep a `Set<AnyCancellable>` on the VC. |
| **No replay** | `onEvent` uses `PassthroughSubject` — new subscribers **do not** get past outputs. |

---

## 2. Folder layout

```text
Features/
  OrderConfirm/
    Flux/          # same as SwiftUI — can be shared
      …
    OrderConfirmViewController.swift
```

---

## 3. New-screen checklist

1. Full Flux stack of 7 types + ViewModel typealias (see [SCREEN_DESIGN_SWIFTUI.md](SCREEN_DESIGN_SWIFTUI.md)).
2. `OrderConfirmViewController` with `init(viewModel:)`.
3. `viewDidLoad`: `setupUI` → **`bindViewModel()`** → **`apply(viewModel.state)`** → `send(.appear)` (bind before apply so you do not miss outputs from `accept` at init).
4. `bindViewModel`: `onEvent.receive(on: .main).sink { … }.store(in: &cancellables)`.
5. UI actions → `send(.input(...))`.

---

## 4. ViewController template

Assume the `OrderConfirm*` Flux types already exist. A UIKit Store should emit `.render` (and toast/navigate when needed):

```swift
public func accept(state: OrderConfirmState) {
    let previous = last
    currentState = state
    last = state
    if previous != state {
        onEvent?(.render(state))
    }
}
```

```swift
import UIKit
import Combine
import FluxSdk

public final class OrderConfirmViewController: UIViewController {

    private let viewModel: OrderConfirmViewModel
    private var cancellables = Set<AnyCancellable>()

    private let titleField = UITextField()
    private let errorLabel = UILabel()
    private let submitButton = UIButton(type: .system)

    public init(viewModel: OrderConfirmViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    public required init?(coder: NSCoder) { nil }

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupViews()
        setupLayout()
        bindViewModel()
        apply(state: viewModel.state) // required — no replay
        viewModel.send(.input(.appear))
    }

    private func bindViewModel() {
        viewModel.onEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] output in
                guard let self else { return }
                switch output {
                case .render(let state):
                    self.apply(state: state)
                case .showToast(let message):
                    // short HUD / alert
                    print(message)
                }
            }
            .store(in: &cancellables)
    }

    private func apply(state: OrderConfirmState) {
        if titleField.text != state.title {
            titleField.text = state.title
        }
        errorLabel.text = state.errorMessage
        errorLabel.isHidden = (state.errorMessage == nil)
        submitButton.isEnabled = state.canSubmit
    }

    @objc private func titleChanged() {
        viewModel.send(.input(.titleChanged(titleField.text ?? "")))
    }

    @objc private func tapSubmit() {
        viewModel.send(.input(.tapSubmit))
    }

    // setupViews / setupLayout: create controls, constraints, addTarget …
}
```

**Text-field loops:** assigning `text` in `apply` can fire `.editingChanged` — compare strings or use an `isApplyingState` flag.

---

## 5. Suggested Event Output (UIKit)

```swift
enum Output {
    case render(OrderConfirmState)
    case showToast(String)
    case reloadTable
    case openDetail(Item)
}
```

| Output | Use when |
|--------|----------|
| `.render` | Update labels, buttons, visibility |
| `.reloadTable` | List changed → `tableView.reloadData()` / diffable |
| `.showToast` / `.openDetail` | One-shot; optionally `send` to clear selection afterward |

---

## 6. `UITableView` / pagination / refresh

| Task | Approach |
|------|----------|
| Data source | Read `viewModel.state` after `.render` |
| Reload | Store emits when the list changes → `reloadData` / snapshot |
| Select | `didSelect` → `send(.input(.selectRow(id)))` |
| Pull to refresh | `UIRefreshControl` → `send(.pullToRefresh)`; end refreshing when `phase != .refreshing` |
| Load more | Near-end `willDisplay` → `send(.loadMore)` |

Example: `TestApp/.../Feed/FeedViewController.swift`.

---

## 7. Navigation & DI

```swift
let creator = OrderConfirmActionCreator(service: mock)
let vm = OrderConfirmViewModel(
    initialState: .init(),
    store: OrderConfirmStore(),
    reducer: OrderConfirmReducer(),
    actionCreator: creator
)
navigationController?.pushViewController(
    OrderConfirmViewController(viewModel: vm),
    animated: true
)
```

- **Do not** create a second `Store()` outside the ViewModel.
- Accessibility: set `accessibilityIdentifier` on roots/controls for stable UITests (see TestApp).

---

## 8. Combine & lifecycle

- `cancellables` is a VC property.
- You may also observe `viewModel.$state`, but **`onEvent` + `.render` + initial apply** is usually enough.
- Alerts/toasts from output: dismiss, then `send` to clear a toast flag in state if state still holds it.

---

## 9. SwiftUI vs UIKit

| Task | SwiftUI | UIKit |
|------|---------|-------|
| Send input | `send(.input(...))` | Same |
| Show state | `viewModel.state` in `body` | `apply(state:)` |
| One-shot | `.onReceive(onEvent)` | `onEvent.sink` |
| Snapshot on open | Via `@Published` | **Must** `apply(viewModel.state)` when binding |

---

## 10. Anti-patterns

| Avoid | Why |
|-------|-----|
| Subscribe to `onEvent` only, never apply initially | You miss state if nothing emits right away |
| Business logic in the VC | Hard to test; breaks one-way flow |
| Calling `store.accept` from the VC | Bypasses the reducer |
| Singleton repo when two screens must be independent | Use DI `init(repository:)` |

---

## 11. Related

- [README.md](README.md)
- [SCREEN_DESIGN_SWIFTUI.md](SCREEN_DESIGN_SWIFTUI.md)
- [TestApp/README.md](TestApp/README.md)
