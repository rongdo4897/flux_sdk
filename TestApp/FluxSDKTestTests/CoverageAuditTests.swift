import Combine
import XCTest
@testable import FluxSDKTest

/// Fills remaining edge cases so every Input / Action / Output / Scenario path is exercised.
final class CoverageAuditTests: XCTestCase {
    private var bags = Set<AnyCancellable>()

    override func tearDown() {
        bags.removeAll()
        super.tearDown()
    }

    private func settle(_ seconds: TimeInterval = 0.2) {
        let exp = expectation(description: UUID().uuidString)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { exp.fulfill() }
        wait(for: [exp], timeout: seconds + 1.5)
    }

    // MARK: - Feed

    func testFeedChangeScenario_allCases() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 3, totalItems: 3, delay: 0)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: FeedActionCreator(repository: repo)
        )
        vm.send(.input(.appear))
        settle(0.25)

        for scenario in FeedDemoScenario.allCases {
            vm.send(.input(.changeScenario(scenario)))
            settle(0.3)
            XCTAssertEqual(vm.state.scenario, scenario, "scenario \(scenario)")
            switch scenario {
            case .normal:
                XCTAssertFalse(vm.state.items.isEmpty)
            case .empty:
                XCTAssertTrue(vm.state.isEmptyContent)
            case .loadError:
                XCTAssertTrue(vm.state.showsError)
            case .loadMoreError:
                XCTAssertFalse(vm.state.items.isEmpty)
                XCTAssertTrue(vm.state.hasMore)
            }
        }
    }

    func testFeedRetryAfterLoadMoreError() {
        let repo = FeedMockRepository(scenario: .loadMoreError, pageSize: 5, totalItems: 20, delay: 0)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: FeedActionCreator(repository: repo)
        )
        vm.send(.input(.appear))
        settle(0.25)
        vm.send(.input(.loadMore))
        settle(0.3)
        XCTAssertNotNil(vm.state.errorMessage)
        XCTAssertFalse(vm.state.items.isEmpty)

        repo.scenario = .normal
        let before = vm.state.items.count
        vm.send(.input(.retry))
        settle(0.3)
        XCTAssertNil(vm.state.errorMessage)
        XCTAssertGreaterThan(vm.state.items.count, before)
    }

    func testFeedTapUnknownItemAndOpenDetailOutput() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 2, totalItems: 2, delay: 0)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: FeedActionCreator(repository: repo)
        )
        vm.send(.input(.appear))
        settle(0.25)

        vm.send(.input(.tapItem("no-such")))
        settle(0.15)
        XCTAssertNil(vm.state.selectedItem)

        let open = expectation(description: "openDetail")
        vm.onEvent.sink { output in
            if case .openDetail(let item) = output {
                XCTAssertEqual(item.id, "item-1")
                open.fulfill()
            }
        }.store(in: &bags)
        vm.send(.input(.tapItem("item-1")))
        wait(for: [open], timeout: 2)
    }

    func testFeedLoadMoreBlockedWhileErrorPresent() {
        let repo = FeedMockRepository(scenario: .loadMoreError, pageSize: 5, totalItems: 20, delay: 0)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: FeedActionCreator(repository: repo)
        )
        vm.send(.input(.appear))
        settle(0.25)
        vm.send(.input(.loadMore))
        settle(0.3)
        let count = vm.state.items.count
        XCTAssertNotNil(vm.state.errorMessage)
        vm.send(.input(.loadMore))
        settle(0.25)
        XCTAssertEqual(vm.state.items.count, count)
    }

    func testFeedReducerEmptyLoadSucceededStatus() {
        var state = FeedState()
        FeedReducer().reduce(
            action: .loadSucceeded(items: [], page: 1, hasMore: false, replace: true),
            state: &state
        )
        XCTAssertTrue(state.items.isEmpty)
        XCTAssertTrue(state.statusLine.contains("Empty"))
        XCTAssertEqual(state.phase, .idle)
    }

    func testFeedMockLoadErrorOnPageTwo() {
        let repo = FeedMockRepository(scenario: .loadError, delay: 0)
        let exp = expectation(description: "p2")
        repo.fetch(page: 2) { result in
            if case .failure = result {
                exp.fulfill()
            } else {
                XCTFail("expected failure")
            }
        }
        wait(for: [exp], timeout: 1)
    }

    // MARK: - Counter

    func testCounterReducerAllActionsAndNegativeLimit() {
        var state = CounterState()
        let reducer = CounterReducer()
        reducer.reduce(action: .setValue(3), state: &state)
        reducer.reduce(action: .setStep(2), state: &state)
        reducer.reduce(action: .setLastOp("x"), state: &state)
        XCTAssertEqual(state.value, 3)
        XCTAssertEqual(state.step, 2)

        let vm = CounterViewModel(initialState: .init())
        let limit = expectation(description: "neg-limit")
        vm.onEvent.sink { output in
            if case .didHitLimit(let value) = output, value <= -10 {
                limit.fulfill()
            }
        }.store(in: &bags)
        for _ in 0..<10 { vm.send(.input(.decrement)) }
        wait(for: [limit], timeout: 2)
        XCTAssertEqual(vm.state.value, -10)
    }

    func testCounterAllStepOptions() {
        let vm = CounterViewModel(initialState: .init())
        for step in [1, 5, 10] {
            vm.send(.input(.stepChanged(step)))
            settle(0.1)
            XCTAssertEqual(vm.state.step, step)
        }
    }

    // MARK: - Form

    func testFormWhitespaceTitleCannotSubmit() {
        var state = FormState()
        FormReducer().reduce(action: .setTitle("   "), state: &state)
        XCTAssertFalse(state.canSubmit)

        let vm = FormViewModel(
            initialState: .init(),
            store: FormStore(),
            reducer: FormReducer(),
            actionCreator: FormActionCreator(service: FormMockService(delay: 0))
        )
        vm.send(.input(.titleChanged("   ")))
        settle(0.12)
        XCTAssertFalse(vm.state.canSubmit)
        vm.send(.input(.tapSubmit))
        settle(0.15)
        XCTAssertNotNil(vm.state.errorMessage)
    }

    func testFormReducerLoadingAndSuccessOutput() {
        var state = FormState()
        let reducer = FormReducer()
        reducer.reduce(action: .setLoading(true), state: &state)
        XCTAssertTrue(state.isLoading)
        reducer.reduce(action: .submitSucceeded("ok"), state: &state)
        XCTAssertFalse(state.isLoading)
        XCTAssertEqual(state.submitCount, 1)

        let vm = FormViewModel(
            initialState: .init(),
            store: FormStore(),
            reducer: FormReducer(),
            actionCreator: FormActionCreator(service: FormMockService(delay: 0))
        )
        let success = expectation(description: "showSuccess")
        vm.onEvent.sink { output in
            if case .showSuccess = output { success.fulfill() }
        }.store(in: &bags)
        vm.send(.input(.titleChanged("T")))
        vm.send(.input(.tapSubmit))
        wait(for: [success], timeout: 2)
    }

    // MARK: - Login

    func testLoginReducerAllActionsAndEmptyUsername() {
        var state = LoginState()
        let reducer = LoginReducer()
        reducer.reduce(action: .setUsername("u"), state: &state)
        reducer.reduce(action: .setPassword("secret"), state: &state)
        reducer.reduce(action: .setLoading(true), state: &state)
        reducer.reduce(action: .loginSucceeded, state: &state)
        XCTAssertTrue(state.isLoggedIn)
        reducer.reduce(action: .loginFailed("e"), state: &state)
        XCTAssertFalse(state.isLoggedIn)
        reducer.reduce(action: .logout, state: &state)
        XCTAssertEqual(state.password, "")

        let vm = LoginViewModel(
            initialState: .init(),
            store: LoginStore(),
            reducer: LoginReducer(),
            actionCreator: LoginActionCreator(auth: AuthMockService(delay: 0))
        )
        vm.send(.input(.usernameChanged("")))
        vm.send(.input(.passwordChanged("secret")))
        settle(0.12)
        XCTAssertFalse(vm.state.canLogin)
        vm.send(.input(.tapLogin))
        settle(0.15)
        XCTAssertNotNil(vm.state.errorMessage)
    }

    // MARK: - Search

    func testSearchReducerAllActionsAndEmptyQuery() {
        var state = SearchState()
        let reducer = SearchReducer()
        let items = [SearchItem(id: "1", title: "A", tags: ["t"])]
        reducer.reduce(action: .setAll(items), state: &state)
        reducer.reduce(action: .setQuery("q"), state: &state)
        reducer.reduce(action: .setSearching(true), state: &state)
        reducer.reduce(action: .setResults([]), state: &state)
        reducer.reduce(action: .select("1"), state: &state)
        XCTAssertEqual(state.query, "q")
        XCTAssertTrue(state.isSearching)
        XCTAssertEqual(state.emptyHint, "Không có kết quả")
        XCTAssertEqual(state.selectedID, "1")

        let vm = SearchViewModel(
            initialState: .init(),
            store: SearchStore(),
            reducer: SearchReducer(),
            actionCreator: SearchActionCreator(index: SearchMockIndex(delay: 0))
        )
        vm.send(.input(.appear))
        settle(0.15)
        vm.send(.input(.queryChanged("flux")))
        settle(0.2)
        XCTAssertFalse(vm.state.results.isEmpty)
        vm.send(.input(.queryChanged("")))
        settle(0.2)
        XCTAssertEqual(vm.state.results.count, vm.state.allItems.count)

        vm.send(.input(.tapResult("missing-id")))
        settle(0.12)
        // Store only opens when item exists in results/all
        XCTAssertEqual(vm.state.selectedID, "missing-id")
    }

    // MARK: - Todo

    func testTodoOutputsAndAppearIdempotentAndClearZero() {
        let vm = TodoViewModel(initialState: .init())
        let added = expectation(description: "didAdd")
        vm.onEvent.sink { output in
            if case .didAdd = output { added.fulfill() }
        }.store(in: &bags)

        vm.send(.input(.appear))
        settle(0.15)
        let seeded = vm.state.items.count
        vm.send(.input(.appear))
        settle(0.12)
        XCTAssertEqual(vm.state.items.count, seeded)

        vm.send(.input(.draftChanged("Extra")))
        vm.send(.input(.add))
        wait(for: [added], timeout: 2)

        // Clear when nothing done → Cleared 0
        let onlyActive = TodoViewModel(initialState: .init())
        onlyActive.send(.input(.draftChanged("A")))
        onlyActive.send(.input(.add))
        settle(0.15)
        // Make sure no done items from seed — fresh VM without appear
        onlyActive.send(.input(.clearCompleted))
        settle(0.15)
        XCTAssertEqual(onlyActive.state.lastMessage, "Cleared 0 items")
    }

    func testTodoDidClearCompletedOutput() {
        let vm = TodoViewModel(initialState: .init())
        vm.send(.input(.appear))
        settle(0.15)
        let cleared = expectation(description: "cleared")
        vm.onEvent.sink { output in
            if case .didClearCompleted(let count) = output {
                XCTAssertGreaterThan(count, 0)
                cleared.fulfill()
            }
        }.store(in: &bags)
        vm.send(.input(.clearCompleted))
        wait(for: [cleared], timeout: 2)
    }

    // MARK: - Wizard

    func testWizardEmptyEmailNextAndStepClamp() {
        var state = WizardState()
        WizardReducer().reduce(action: .setStep(99), state: &state)
        XCTAssertEqual(state.stepIndex, state.stepCount - 1)
        WizardReducer().reduce(action: .setStep(-5), state: &state)
        XCTAssertEqual(state.stepIndex, 0)

        let vm = WizardViewModel(initialState: .init())
        vm.send(.input(.nameChanged("A")))
        vm.send(.input(.next))
        settle(0.12)
        vm.send(.input(.emailChanged("")))
        vm.send(.input(.next))
        settle(0.12)
        XCTAssertEqual(vm.state.errorMessage, "Nhập email hoặc Skip.")
        XCTAssertEqual(vm.state.stepIndex, 1)
    }

    // MARK: - Settings theme titles / summary

    func testSettingsThemeTitlesAndSummary() {
        XCTAssertEqual(AppTheme.allCases.map(\.title).count, 3)
        var state = SettingsState()
        state.notificationsEnabled = false
        state.analyticsEnabled = true
        state.theme = .light
        state.fontScale = 110
        XCTAssertTrue(state.summary.contains("theme=light"))
        XCTAssertTrue(state.summary.contains("scale=110%"))
    }

    // MARK: - TodoFilter titles

    func testTodoFilterTitles() {
        XCTAssertEqual(TodoFilter.allCases.map(\.title), ["Tất cả", "Active", "Done"])
    }
}
