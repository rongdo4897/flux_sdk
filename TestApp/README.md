# FluxSDK TestApp

Demo app and test harness for the **FluxSdk** package, located at `flux_sdk/TestApp/`.

Open: **`FluxSDKTest.xcodeproj`** (local SPM `..` → product `FluxSdk`).

---

## Requirements

| Item | Value |
|------|-------|
| Xcode | 16+ (objectVersion 77, file-system synchronized groups) |
| Deployment | iOS **17.0** |
| Bundle ID | `com.ken.FluxSDKTest` |
| Targets | `FluxSDKTest`, `FluxSDKTestTests`, `FluxSDKTestUITests` |

---

## Run

```bash
# Unit + UI (Simulator)
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
cd TestApp
xcodebuild -scheme FluxSDKTest \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' \
  -parallel-testing-enabled NO \
  test

# Package only (from flux_sdk root)
cd .. && swift test
```

Or run the **FluxSDKTest** scheme in Xcode.

---

## Catalog (16 screens)

Home: `CatalogViewController` — each feature has **UIKit** + **SwiftUI**.

| Section | Demo | Main behavior |
|---------|------|----------------|
| **Feed** | UIKit / SwiftUI | Load, pull-to-refresh, load more, tap, empty/error/retry; Scenario menu |
| **Counter** | UIKit / SwiftUI | Sync ±, step 1/5/10, reset; output `didHitLimit` when \|value\| ≥ 10 |
| **Form** | UIKit / SwiftUI | Title validation, async submit, success/error, DI service |
| **Login** | UIKit / SwiftUI | Auth mock (`password=secret`), toast + `navigateHome`, logout |
| **Search** | UIKit / SwiftUI | Async filter by title/tag, tap → `openResult`, clear query |
| **Todo** | UIKit / SwiftUI | CRUD, filter all/active/done, clear completed |
| **Settings** | UIKit / SwiftUI | Toggles, theme, font scale, reset → `didReset` |
| **Wizard** | UIKit / SwiftUI | Multi-step validation, skip email, finish, restart |

### Feed scenarios

`FeedDemoScenario`: **normal** · **empty** · **loadError** · **loadMoreError** (menu on the Feed screen).

### SwiftUI Back

SwiftUI is hosted by `SwiftUIFeatureHostController`: hides the UIKit nav bar (avoids a double bar) and provides a **Back** button that pops to the catalog.

---

## Folder structure

```text
TestApp/
  FluxSDKTest.xcodeproj/
  FluxSDKTest/
    CatalogViewController.swift
    AppDelegate.swift / SceneDelegate.swift
    Features/
      Shared/SwiftUIFeatureHostController.swift
      Feed/          # split Flux/ + UIKit + SwiftUI
      Counter/       # split Flux/ (State…ViewModel)
      Form/          # FormFlux.swift monolith + views
      Login/
      Search/
      Todo/          # split Flux/
      Settings/
      Wizard/
  FluxSDKTestTests/
    FeatureFluxTests.swift
    ExhaustiveFeatureTests.swift
    CoverageAuditTests.swift
  FluxSDKTestUITests/
    FluxSDKTestUITests.swift
```

Recommended split Flux layout (like **Counter** / **Todo** / **Feed**):

```text
Flux/
  *State.swift  *Action.swift  *Event.swift
  *Reducer.swift  *Store.swift  *ActionCreator.swift
  *ViewModel.swift
```

---

## Dependency injection in demos

ActionCreators support `required convenience init()` + `init(dependency:)`:

| Feature | Injected protocol / type |
|---------|--------------------------|
| Feed | `FeedServing` / `FeedMockRepository` |
| Form | `FormSubmitting` / `FormMockService` |
| Login | `AuthServing` / `AuthMockService` |
| Search | `SearchIndexing` / `SearchMockIndex` |

```swift
let vm = FeedViewModel(
    initialState: .init(),
    store: FeedStore(),
    reducer: FeedReducer(),
    actionCreator: FeedActionCreator(
        repository: FeedMockRepository(scenario: .normal, delay: 0)
    )
)
```

---

## Test matrix

Current `func test` counts (update when adding/removing): **14** package + **65** app unit + **17** UI ≈ **96**.

| Suite | Target | Files | Coverage |
|-------|--------|-------|----------|
| Package | `FluxSdkTests` | `FluxViewModelTests.swift` (+ fixtures) | DI, ignore output `send`, PassthroughSubject (no replay), burst sync `sendAction`, async effect, Equatable skip, output order, multi-VM, reducer helper, `asInput`/`asOutput` |
| App unit | `FluxSDKTestTests` | `FeatureFluxTests` · `ExhaustiveFeatureTests` · `CoverageAuditTests` | Inputs/Actions/Outputs/scenarios for 8 features + edges (retry load-more, whitespace form, negative counter limit, …) |
| UI | `FluxSDKTestUITests` | `FluxSDKTestUITests.swift` | Catalog 16 rows, main UIKit flows, SwiftUI smoke open for each screen |

Accessibility ID prefixes (examples):

- `catalog.table`, `catalog.row.feedUIKit`
- `counter.uikit.value`, `swiftui.nav.back`
- `login.uikit.status`, `wizard.uikit.finish`, …

---

## Implementation notes

1. UIKit: always `apply(viewModel.state)` when binding — `onEvent` does not replay.
2. Feed: request token in ActionCreator to drop stale results when scenario changes / refresh.
3. UIKit Store: emit `.render` + one-shots (toast, openDetail, completed, …).
4. Team / signing: adjust `DEVELOPMENT_TEAM` in the pbxproj if needed.

---

## Related

- SDK architecture: [../README.md](../README.md)
- SwiftUI template: [../SCREEN_DESIGN_SWIFTUI.md](../SCREEN_DESIGN_SWIFTUI.md)
- UIKit template: [../SCREEN_DESIGN_UIKIT.md](../SCREEN_DESIGN_UIKIT.md)
