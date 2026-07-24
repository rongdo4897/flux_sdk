# Designing SwiftUI screens with FluxSdk

Guide and **template** for SwiftUI screens using **FluxSdk**: `FluxViewModel`, `ObservableObject`, `@Published`, `send`.

**Prefer reading `viewModel.state`.** After each `accept`, the ViewModel syncs `@Published` from `store.currentState` on the main queue. A SwiftUI-oriented Store **does not have to** call `onEvent` — `enum Output {}` can be empty, or only used for one-shots (toast, navigate).

`onEvent` / richer `Output` cases are mainly for UIKit or side channels — see [SCREEN_DESIGN_UIKIT.md](SCREEN_DESIGN_UIKIT.md).

Runnable reference: [TestApp/](TestApp/) (Counter, Form, Feed, Login, Search, Todo, Settings, Wizard).

---

## 1. Principles

| Principle | Detail |
|-----------|--------|
| **One way** | The View only `send(.input(...))` and reads `viewModel.state`. |
| **No reducer/store from the View** | All state changes: ActionCreator → Action → Reducer → Store. |
| **Pure reducer** | No URLSession / `UserDefaults` in the reducer. |
| **Side effects** | Only in `FluxActionCreator`. |
| **Threading** | `@Published` and `onEvent` land on main; keep UI work on main. |
| **Equatable** | `State` must be `Equatable` (`FluxState: Equatable`). |

---

## 2. Folder layout

```text
Features/
  OrderConfirm/
    Flux/
      OrderConfirmState.swift
      OrderConfirmAction.swift
      OrderConfirmEvent.swift
      OrderConfirmStore.swift
      OrderConfirmReducer.swift
      OrderConfirmActionCreator.swift
      OrderConfirmViewModel.swift
    OrderConfirmView.swift
```

- **`Flux/`**: do not `import SwiftUI`.
- **`*View.swift`**: `import SwiftUI` + `FluxSdk`.

The same `Flux/` stack can be shared with UIKit.

---

## 3. New-screen checklist

1. Pick a prefix (e.g. `OrderConfirm`).
2. `State` (`FluxState` / `Equatable`).
3. `Action` (`FluxAction`).
4. `Event` (`Input` / `Output`, `asInput` / `asOutput`).
5. `Reducer` (`FluxReducer`).
6. `Store` (`FluxStore`) — SwiftUI: usually only assign `currentState` in `accept`; call `onEvent` if you need toast/navigate.
7. `ActionCreator` (`FluxActionCreator`) — inject services via a custom `init` + `required convenience init()`.
8. `typealias …ViewModel = FluxViewModel<…>`.
9. View: `@StateObject`, bind `state` ↔ `send`, `.onAppear`, optional `.onReceive(viewModel.onEvent)`.

---

## 4. Template — file by file

### 4.1 State

```swift
import Foundation
import FluxSdk

public struct OrderConfirmState: FluxState {
    public init() {}

    public var title: String = ""
    public var isLoading: Bool = false
    public var errorMessage: String?
    public var canSubmit: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading }
}
```

### 4.2 Action

```swift
import Foundation
import FluxSdk

public enum OrderConfirmAction: FluxAction {
    case setTitle(String)
    case setLoading(Bool)
    case submitSucceeded
    case submitFailed(String)
}
```

### 4.3 Event

```swift
import Foundation
import FluxSdk

public enum OrderConfirmEvent: FluxEvent {
    case input(Input)
    case output(Output)

    public enum Input {
        case appear
        case titleChanged(String)
        case tapSubmit
    }

    /// SwiftUI may leave this empty; add cases for one-shots when needed.
    public enum Output {}

    public var asInput: Input? {
        if case let .input(v) = self { return v }
        return nil
    }

    public var asOutput: Output? {
        if case let .output(v) = self { return v }
        return nil
    }
}
```

### 4.4 Reducer

```swift
import Foundation
import FluxSdk

public struct OrderConfirmReducer: FluxReducer {
    public typealias State = OrderConfirmState
    public typealias Action = OrderConfirmAction

    public init() {}

    public func reduce(action: OrderConfirmAction, state: inout OrderConfirmState) {
        switch action {
        case .setTitle(let text):
            state.title = text
            state.errorMessage = nil
        case .setLoading(let loading):
            state.isLoading = loading
        case .submitSucceeded:
            state.isLoading = false
            state.errorMessage = nil
        case .submitFailed(let message):
            state.isLoading = false
            state.errorMessage = message
        }
    }
}
```

### 4.5 Store (SwiftUI-oriented)

```swift
import Foundation
import FluxSdk

public final class OrderConfirmStore: FluxStore {
    public typealias State = OrderConfirmState
    public typealias Event = OrderConfirmEvent

    public required init() {}

    public var onEvent: ((OrderConfirmEvent.Output) -> Void)?
    public private(set) var currentState: OrderConfirmState = .init()

    public func accept(state: OrderConfirmState) {
        currentState = state
        // onEvent is optional — the ViewModel still publishes @Published state.
    }
}
```

### 4.6 ActionCreator (with DI)

```swift
import Foundation
import FluxSdk

public protocol OrderSubmitting {
    func submit(title: String, completion: @escaping (Result<Void, Error>) -> Void)
}

public final class OrderConfirmActionCreator: FluxActionCreator {
    public typealias State = OrderConfirmState
    public typealias Action = OrderConfirmAction
    public typealias Event = OrderConfirmEvent

    private let service: OrderSubmitting

    public required convenience init() {
        self.init(service: /* default mock / live */ DefaultOrderService())
    }

    public init(service: OrderSubmitting) {
        self.service = service
    }

    public func handle(
        input: OrderConfirmEvent.Input,
        currentState: OrderConfirmState,
        sendAction: @escaping (OrderConfirmAction) -> Void
    ) {
        switch input {
        case .appear:
            break
        case .titleChanged(let text):
            sendAction(.setTitle(text))
        case .tapSubmit:
            guard currentState.canSubmit else { return }
            sendAction(.setLoading(true))
            service.submit(title: currentState.title) { result in
                switch result {
                case .success:
                    sendAction(.submitSucceeded)
                case .failure(let error):
                    sendAction(.submitFailed(error.localizedDescription))
                }
            }
        }
    }
}
```

Test:

```swift
let vm = OrderConfirmViewModel(
    initialState: .init(),
    store: OrderConfirmStore(),
    reducer: OrderConfirmReducer(),
    actionCreator: OrderConfirmActionCreator(service: MockService(delay: 0))
)
```

### 4.7 ViewModel typealias

```swift
import Foundation
import FluxSdk

public typealias OrderConfirmViewModel = FluxViewModel<
    OrderConfirmState,
    OrderConfirmAction,
    OrderConfirmEvent,
    OrderConfirmStore,
    OrderConfirmReducer,
    OrderConfirmActionCreator
>
```

### 4.8 View

```swift
import SwiftUI
import FluxSdk

public struct OrderConfirmView: View {
    @StateObject private var viewModel: OrderConfirmViewModel

    public init(
        viewModel: @autoclosure @escaping () -> OrderConfirmViewModel = .init(initialState: .init())
    ) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    public var body: some View {
        Form {
            Section {
                TextField("Title", text: titleBinding)
                if let error = viewModel.state.errorMessage {
                    Text(error).foregroundStyle(.red)
                }
            }
            Section {
                Button("Submit") { viewModel.send(.input(.tapSubmit)) }
                    .disabled(!viewModel.state.canSubmit)
            }
        }
        .navigationTitle("Confirm")
        .onAppear { viewModel.send(.input(.appear)) }
    }

    private var titleBinding: Binding<String> {
        Binding(
            get: { viewModel.state.title },
            set: { viewModel.send(.input(.titleChanged($0))) }
        )
    }
}

#Preview {
    NavigationStack { OrderConfirmView() }
}
```

---

## 5. Common UI patterns in TestApp

| Need | Approach |
|------|----------|
| Pull to refresh | `.refreshable { send(.pullToRefresh); await waitUntilNotRefreshing() }` — local helper that awaits until `state.phase != .refreshing` (see `FeedView`; **not** provided by the SDK) |
| Load more | Last row `.onAppear { send(.input(.loadMore)) }` |
| Loading / empty / error | Branch on `state` (`ProgressView`, `ContentUnavailableView`, Retry) |
| Navigation one-shot | `selectedItem` in state + `navigationDestination`, or `onReceive(viewModel.onEvent)` |
| Toast | `onReceive` + local `@State`, then `send(.dismissToast)` |

Full examples: `TestApp/.../Features/Feed/FeedView.swift`, `Counter/CounterView.swift`, `Wizard/WizardView.swift`.

---

## 6. `Output` / `onEvent` with SwiftUI

| Approach | When |
|----------|------|
| Only `viewModel.state` | Pure state-driven screens |
| Empty `enum Output {}` | Valid; Store need not call `onEvent` |
| `onReceive(viewModel.onEvent)` | Toast, analytics, one-shot navigation |
| **No replay** | New subscribers **do not** get past outputs — do not rely on replay |

---

## 7. Navigation

- Parent passes a `ViewModel` or creates one in `@StateObject`.
- Child only `send`s on the shared VM or its own VM — never mutate `Store` directly.
- TestApp hosts SwiftUI inside UIKit via `SwiftUIFeatureHostController` (explicit **Back** pops UIKit).

---

## 8. Preview & tests

- Preview: `OrderConfirmViewModel(initialState: …)` with edge states (loading / error).
- Unit tests: pure reducer + ViewModel + mocked ActionCreator (`delay: 0`).
- Package tests: `Tests/FluxSdkTests/` — publish behavior, PassthroughSubject, DI, burst `sendAction`.

---

## 9. Related

- API overview: [README.md](README.md)
- UIKit: [SCREEN_DESIGN_UIKIT.md](SCREEN_DESIGN_UIKIT.md)
- Demos: [TestApp/README.md](TestApp/README.md)
