# flux_sdk — FluxSdk

A minimal Swift Package for **Flux / unidirectional data flow** on SwiftUI and UIKit:

- UI sends **input** via `viewModel.send(.input(...))`
- **ActionCreator** produces **actions** (the only place side effects are allowed)
- **Reducer** updates **state** purely
- **Store** holds state and emits one-shot **outputs**
- **FluxViewModel** wires the layers and exposes `@Published state` + Combine `onEvent`

No HelperSdk or UI-framework dependency — **Foundation** + **Combine** only.

---

## Requirements

| Item | Value |
|------|-------|
| Swift tools | 5.10+ |
| iOS | 15+ (`Package.swift`) |
| macOS | 14+ |
| tvOS | 17+ |
| watchOS | 10+ |
| visionOS | 1+ |
| Dependencies | None (Foundation + Combine only) |

> The TestApp demos target **iOS 17+** (SwiftUI `ContentUnavailableView`, `navigationDestination`, …).

---

## Installation (Swift Package Manager)

### In an Xcode app

**File → Add Package Dependencies…** → local path or git URL of this repo, then link product **`FluxSdk`**.

### In `Package.swift`

```swift
dependencies: [
    .package(path: "../flux_sdk") // or .package(url: "<URL>", branch: "main")
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "FluxSdk", package: "flux_sdk")
        ]
    )
]
```

```swift
import FluxSdk
```

---

## Architecture

```mermaid
flowchart TD
    UI["SwiftUI / UIKit"]
    VM1[FluxViewModel]
    AC[FluxActionCreator]
    R[FluxReducer]
    ST[FluxStore]
    VM2[FluxViewModel]

    UI -->|"send input"| VM1
    VM1 -->|"handle input"| AC
    AC -->|"Action"| R
    R -->|"new State"| ST
    ST -->|"Output via onEvent"| VM2
    VM2 -->|"Published state and onEvent"| UI
```

Logical pipeline (what the diagram shows):

`UI → ViewModel → ActionCreator → Reducer → Store → ViewModel → UI`

`FluxViewModel` is the **orchestrator**: it owns the `sendAction` callback so ActionCreator never talks to Reducer/Store directly. Inside that callback the code still runs in order:

`reduce(action)` → `store.accept(state)` → publish `@Published` + flush `onEvent`.

1. UI calls `send` with a `FluxEvent` where `asInput != nil` (output-only events are ignored).
2. ViewModel snapshots `currentState` and calls `ActionCreator.handle`.
3. Each `sendAction` runs on the **flux queue** (re-entrant / sync when already on that queue).
4. Reducer updates state → `store.accept(state:)`.
5. Store may call `onEvent` multiple times inside `accept`; ViewModel **batches** outputs, then on **main**:
   - assigns `@Published state` if changed (`FluxState: Equatable`)
   - emits each output through a `PassthroughSubject` (`onEvent`)

### Rules

| Layer | Allowed | Not allowed |
|-------|---------|-------------|
| View / VC | `send`, read `state`, subscribe `onEvent` | Call reducer/store directly |
| ActionCreator | API, timer, repo, analytics | Mutate state directly |
| Reducer | Pure state updates | I/O, async, randomness |
| Store | Diff state → emit Output | Heavy business logic |

---

## Public API (`Sources/FluxSdk`)

### Markers & event — `FluxTypes.swift`

```swift
public protocol FluxState: Equatable {}
public protocol FluxAction {}

public protocol FluxEvent {
    associatedtype Input
    associatedtype Output
    var asInput: Input? { get }
    var asOutput: Output? { get }
}

public protocol FluxConstructible {
    init()
}
```

Common event pattern:

```swift
enum FeatureEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input { case appear, tapSubmit /* … */ }
    enum Output { case render(FeatureState), showToast(String) /* … */ }

    var asInput: Input? { if case let .input(v) = self { return v }; return nil }
    var asOutput: Output? { if case let .output(v) = self { return v }; return nil }
}
```

### Store — `FluxStore.swift`

```swift
public protocol FluxStore: AnyObject, FluxConstructible {
    associatedtype State: FluxState
    associatedtype Event: FluxEvent
    var currentState: State { get }
    var onEvent: ((Event.Output) -> Void)? { get set }
    func accept(state: State)
}
```

In `accept`: assign `currentState`, diff, call `onEvent` for **outputs** (render, toast, navigate, …).  
The ViewModel syncs `@Published` itself — SwiftUI stores can keep `Output` minimal; UIKit usually needs `.render` / one-shots.

### Reducer — `FluxReducer.swift`

```swift
public protocol FluxReducer: FluxConstructible {
    associatedtype State: FluxState
    associatedtype Action: FluxAction
    func reduce(action: Action, state: inout State)
}
```

Helper: `reduce(action:currentState:) -> State`.

### ActionCreator — `FluxActionCreator.swift`

```swift
public protocol FluxActionCreator: AnyObject, FluxConstructible {
    associatedtype State: FluxState
    associatedtype Action: FluxAction
    associatedtype Event: FluxEvent
    func handle(
        input: Event.Input,
        currentState: State,
        sendAction: @escaping (Action) -> Void
    )
}
```

- `currentState` is a snapshot at the **start** of `handle`.
- `sendAction` on the flux queue: consecutive calls in the same `handle` **compose in order** (re-entrant).
- Inject dependencies via `FluxViewModel(initialState:store:reducer:actionCreator:)` — prefer that over singletons in tests.

### ViewModel — `FluxViewModel.swift`

```swift
FluxViewModel<State, Action, Event, Store, Reducer, ActionCreator>: ObservableObject
```

| API | Description |
|-----|-------------|
| `convenience init(initialState:)` | Builds Store / Reducer / Creator via `init()` |
| `init(initialState:store:reducer:actionCreator:)` | **DI** — tests and custom wiring |
| `@Published private(set) var state` | UI snapshot (main) |
| `send(_ event:)` | Handles only when `event.asInput != nil` |
| `onEvent: AnyPublisher<Output, Never>` | One-shot; **no replay** (`PassthroughSubject`) |

Typical typealias:

```swift
typealias FeatureViewModel = FluxViewModel<
    FeatureState, FeatureAction, FeatureEvent,
    FeatureStore, FeatureReducer, FeatureActionCreator
>
```

---

## SwiftUI quick start

```swift
struct FeatureView: View {
    @StateObject private var viewModel = FeatureViewModel(initialState: .init())

    var body: some View {
        List(viewModel.state.items) { item in
            Text(item.title)
                .onTapGesture { viewModel.send(.input(.tapItem(item.id))) }
        }
        .refreshable { viewModel.send(.input(.pullToRefresh)) }
        .onAppear { viewModel.send(.input(.appear)) }
        .onReceive(viewModel.onEvent) { output in
            // toast / navigation one-shot
        }
    }
}
```

Details: [SCREEN_DESIGN_SWIFTUI.md](SCREEN_DESIGN_SWIFTUI.md).

---

## UIKit quick start

```swift
final class FeatureViewController: UIViewController {
    private let viewModel: FeatureViewModel
    private var cancellables = Set<AnyCancellable>()

    override func viewDidLoad() {
        super.viewDidLoad()
        // Bind first, then apply snapshot — onEvent does not replay.
        viewModel.onEvent
            .receive(on: DispatchQueue.main)
            .sink { [weak self] output in
                switch output {
                case .render(let state): self?.apply(state: state)
                case .showToast(let message): /* … */
                }
            }
            .store(in: &cancellables)
        apply(viewModel.state)
        viewModel.send(.input(.appear))
    }
}
```

Details: [SCREEN_DESIGN_UIKIT.md](SCREEN_DESIGN_UIKIT.md).

---

## Suggested feature layout

```text
Features/OrderConfirm/
  Flux/
    OrderConfirmState.swift
    OrderConfirmAction.swift
    OrderConfirmEvent.swift
    OrderConfirmStore.swift
    OrderConfirmReducer.swift
    OrderConfirmActionCreator.swift
    OrderConfirmViewModel.swift   // typealias
  OrderConfirmView.swift          // SwiftUI
  OrderConfirmViewController.swift // UIKit (if needed)
```

Keep `Flux/` free of SwiftUI/UIKit imports so it stays easy to unit-test.

---

## TestApp & testing

| Piece | Path | Role |
|-------|------|------|
| Demo app | [TestApp/](TestApp/) | 8 features × UIKit + SwiftUI (16 screens) |
| Package tests | `Tests/FluxSdkTests/` | `FluxViewModel` / reducer / event behavior |
| App unit tests | `TestApp/FluxSDKTestTests/` | Feature Flux stacks |
| UI tests | `TestApp/FluxSDKTestUITests/` | Catalog + main flows |

```bash
# Package
cd flux_sdk && swift test

# TestApp (full Xcode + Simulator; avoid parallel-clone flakes)
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
cd TestApp
xcodebuild -scheme FluxSDKTest \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' \
  -parallel-testing-enabled NO \
  test
```

TestApp guide: [TestApp/README.md](TestApp/README.md).

---

## Important notes (hardened ViewModel)

1. **`onEvent` does not replay** — UIKit must `apply(viewModel.state)` when binding.
2. **Single publish after `accept`** — no double state updates.
3. **`FluxState: Equatable`** — required; skip publish when state is unchanged.
4. **DI** — inject ActionCreator/repo in tests; avoid hard-coded singletons when isolation matters.
5. **Request cancellation** — the SDK does not cancel for you; use a token/generation in the ActionCreator (see the Feed demo).

---

## Related docs

- [SCREEN_DESIGN_SWIFTUI.md](SCREEN_DESIGN_SWIFTUI.md) — SwiftUI screen template
- [SCREEN_DESIGN_UIKIT.md](SCREEN_DESIGN_UIKIT.md) — UIKit screen template
- [TestApp/README.md](TestApp/README.md) — demo catalog & test matrix
