import XCTest
@testable import FluxSDKTest

final class FeedReducerTests: XCTestCase {
    private let reducer = FeedReducer()

    func testLoadSucceededReplace() {
        var state = FeedState()
        state.items = [FeedItem(id: "old", title: "Old", subtitle: "")]
        reducer.reduce(
            action: .loadSucceeded(
                items: [FeedItem(id: "1", title: "A", subtitle: "s")],
                page: 1,
                hasMore: true,
                replace: true
            ),
            state: &state
        )
        XCTAssertEqual(state.items.map(\.id), ["1"])
        XCTAssertEqual(state.page, 1)
        XCTAssertTrue(state.hasMore)
        XCTAssertEqual(state.phase, .idle)
        XCTAssertNil(state.errorMessage)
    }

    func testLoadSucceededAppendDedupes() {
        var state = FeedState()
        state.items = [FeedItem(id: "1", title: "A", subtitle: "")]
        reducer.reduce(
            action: .loadSucceeded(
                items: [
                    FeedItem(id: "1", title: "A", subtitle: ""),
                    FeedItem(id: "2", title: "B", subtitle: ""),
                ],
                page: 2,
                hasMore: false,
                replace: false
            ),
            state: &state
        )
        XCTAssertEqual(state.items.map(\.id), ["1", "2"])
        XCTAssertFalse(state.hasMore)
    }

    func testLoadFailedSetsError() {
        var state = FeedState()
        state.phase = .loading
        reducer.reduce(action: .loadFailed("boom"), state: &state)
        XCTAssertEqual(state.errorMessage, "boom")
        XCTAssertEqual(state.phase, .idle)
    }

    func testEmptyContentFlags() {
        var state = FeedState()
        XCTAssertTrue(state.isEmptyContent)
        state.phase = .loading
        XCTAssertTrue(state.isInitialLoading)
        state.phase = .idle
        state.errorMessage = "x"
        XCTAssertTrue(state.showsError)
    }
}

final class FeedActionCreatorTests: XCTestCase {
    func testAppearLoadsFirstPage() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 5, totalItems: 12, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )

        let exp = expectation(description: "loaded")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertEqual(vm.state.items.count, 5)
            XCTAssertEqual(vm.state.page, 1)
            XCTAssertTrue(vm.state.hasMore)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testLoadMoreAppends() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 5, totalItems: 12, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )

        let loaded = expectation(description: "page1")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { loaded.fulfill() }
        wait(for: [loaded], timeout: 2)

        let more = expectation(description: "page2")
        vm.send(.input(.loadMore))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            XCTAssertEqual(vm.state.items.count, 10)
            XCTAssertEqual(vm.state.page, 2)
            more.fulfill()
        }
        wait(for: [more], timeout: 2)
    }

    func testEmptyScenario() {
        let repo = FeedMockRepository(scenario: .empty, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let exp = expectation(description: "empty")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            XCTAssertTrue(vm.state.items.isEmpty)
            XCTAssertTrue(vm.state.isEmptyContent)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testLoadErrorScenario() {
        let repo = FeedMockRepository(scenario: .loadError, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let exp = expectation(description: "error")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            XCTAssertNotNil(vm.state.errorMessage)
            XCTAssertTrue(vm.state.showsError)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testTapItemSelectsAndToasts() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 3, totalItems: 3, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let loaded = expectation(description: "loaded")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { loaded.fulfill() }
        wait(for: [loaded], timeout: 2)

        let exp = expectation(description: "tap")
        var sawToast = false
        let bag = vm.onEvent.sink { output in
            if case .showToast = output { sawToast = true }
        }
        vm.send(.input(.tapItem("item-1")))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertEqual(vm.state.selectedItem?.id, "item-1")
            XCTAssertTrue(sawToast)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
        _ = bag
    }

    func testChangeScenarioReloads() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 5, totalItems: 5, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let first = expectation(description: "first")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { first.fulfill() }
        wait(for: [first], timeout: 2)

        let second = expectation(description: "empty")
        vm.send(.input(.changeScenario(.empty)))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            XCTAssertEqual(vm.state.scenario, .empty)
            XCTAssertTrue(vm.state.items.isEmpty)
            second.fulfill()
        }
        wait(for: [second], timeout: 2)
    }

    func testPullToRefreshReplacesItems() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 5, totalItems: 12, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let loaded = expectation(description: "loaded")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { loaded.fulfill() }
        wait(for: [loaded], timeout: 2)
        XCTAssertEqual(vm.state.items.count, 5)

        vm.send(.input(.loadMore))
        let paged = expectation(description: "paged")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { paged.fulfill() }
        wait(for: [paged], timeout: 2)
        XCTAssertEqual(vm.state.items.count, 10)

        let refreshed = expectation(description: "refresh")
        vm.send(.input(.pullToRefresh))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertEqual(vm.state.items.count, 5)
            XCTAssertEqual(vm.state.page, 1)
            XCTAssertNil(vm.state.errorMessage)
            refreshed.fulfill()
        }
        wait(for: [refreshed], timeout: 2)
    }

    func testRetryAfterLoadError() {
        let repo = FeedMockRepository(scenario: .loadError, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let failed = expectation(description: "failed")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { failed.fulfill() }
        wait(for: [failed], timeout: 2)
        XCTAssertTrue(vm.state.showsError)

        repo.scenario = .normal
        repo.pageSize = 4
        repo.totalItems = 4
        let retried = expectation(description: "retried")
        vm.send(.input(.retry))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertNil(vm.state.errorMessage)
            XCTAssertEqual(vm.state.items.count, 4)
            retried.fulfill()
        }
        wait(for: [retried], timeout: 2)
    }

    func testLoadMoreErrorKeepsExistingItems() {
        let repo = FeedMockRepository(scenario: .loadMoreError, pageSize: 5, totalItems: 20, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let loaded = expectation(description: "page1")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { loaded.fulfill() }
        wait(for: [loaded], timeout: 2)
        XCTAssertFalse(vm.state.items.isEmpty)

        let moreFailed = expectation(description: "moreFailed")
        vm.send(.input(.loadMore))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            XCTAssertFalse(vm.state.items.isEmpty)
            XCTAssertNotNil(vm.state.errorMessage)
            XCTAssertFalse(vm.state.showsError) // still has items
            moreFailed.fulfill()
        }
        wait(for: [moreFailed], timeout: 2)
    }

    func testClearSelectionAndDismissToast() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 2, totalItems: 2, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let loaded = expectation(description: "loaded")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { loaded.fulfill() }
        wait(for: [loaded], timeout: 2)

        vm.send(.input(.tapItem("item-1")))
        let selected = expectation(description: "selected")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { selected.fulfill() }
        wait(for: [selected], timeout: 2)
        XCTAssertNotNil(vm.state.selectedItem)
        XCTAssertNotNil(vm.state.toastMessage)

        vm.send(.input(.clearSelection))
        vm.send(.input(.dismissToast))
        let cleared = expectation(description: "cleared")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertNil(vm.state.selectedItem)
            XCTAssertNil(vm.state.toastMessage)
            cleared.fulfill()
        }
        wait(for: [cleared], timeout: 2)
    }

    func testAppearIsIdempotentWhenAlreadyLoaded() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 3, totalItems: 3, delay: 0)
        let creator = FeedActionCreator(repository: repo)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: creator
        )
        let first = expectation(description: "first")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { first.fulfill() }
        wait(for: [first], timeout: 2)
        let count = vm.state.items.count

        vm.send(.input(.appear))
        let second = expectation(description: "second")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertEqual(vm.state.items.count, count)
            second.fulfill()
        }
        wait(for: [second], timeout: 2)
    }
}

final class CounterReducerTests: XCTestCase {
    func testIncrementPathViaViewModel() {
        let vm = CounterViewModel(initialState: .init())
        let exp = expectation(description: "inc")
        vm.send(.input(.stepChanged(5)))
        vm.send(.input(.increment))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertEqual(vm.state.step, 5)
            XCTAssertEqual(vm.state.value, 5)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
    }

    func testLimitOutput() {
        let vm = CounterViewModel(initialState: .init())
        let exp = expectation(description: "limit")
        let bag = vm.onEvent.sink { output in
            if case .didHitLimit = output { exp.fulfill() }
        }
        for _ in 0..<10 {
            vm.send(.input(.increment))
        }
        wait(for: [exp], timeout: 2)
        _ = bag
    }

    func testDecrementAndReset() {
        let vm = CounterViewModel(initialState: .init())
        vm.send(.input(.increment))
        vm.send(.input(.increment))
        vm.send(.input(.decrement))
        let mid = expectation(description: "mid")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { mid.fulfill() }
        wait(for: [mid], timeout: 1)
        XCTAssertEqual(vm.state.value, 1)

        vm.send(.input(.reset))
        let done = expectation(description: "reset")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertEqual(vm.state.value, 0)
            XCTAssertEqual(vm.state.lastOp, "reset")
            done.fulfill()
        }
        wait(for: [done], timeout: 1)
    }
}

final class FormReducerTests: XCTestCase {
    func testCanSubmitRequiresTitle() {
        var state = FormState()
        XCTAssertFalse(state.canSubmit)
        FormReducer().reduce(action: .setTitle("Hi"), state: &state)
        XCTAssertTrue(state.canSubmit)
    }

    func testSubmitSuccessViaDI() {
        let service = FormMockService(delay: 0, shouldFail: false)
        let creator = FormActionCreator(service: service)
        let vm = FormViewModel(
            initialState: .init(),
            store: FormStore(),
            reducer: FormReducer(),
            actionCreator: creator
        )
        vm.send(.input(.titleChanged("Demo")))
        let exp = expectation(description: "ok")
        vm.send(.input(.tapSubmit))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertEqual(vm.state.submitCount, 1)
            XCTAssertNotNil(vm.state.successMessage)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testSubmitFailureViaDI() {
        let service = FormMockService(delay: 0, shouldFail: true)
        let creator = FormActionCreator(service: service)
        let vm = FormViewModel(
            initialState: .init(),
            store: FormStore(),
            reducer: FormReducer(),
            actionCreator: creator
        )
        vm.send(.input(.titleChanged("Demo")))
        let exp = expectation(description: "fail")
        vm.send(.input(.tapSubmit))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertNotNil(vm.state.errorMessage)
            XCTAssertEqual(vm.state.submitCount, 0)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testSubmitRejectedWhenTitleEmpty() {
        let service = FormMockService(delay: 0, shouldFail: false)
        let creator = FormActionCreator(service: service)
        let vm = FormViewModel(
            initialState: .init(),
            store: FormStore(),
            reducer: FormReducer(),
            actionCreator: creator
        )
        let exp = expectation(description: "empty")
        vm.send(.input(.tapSubmit))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertEqual(vm.state.submitCount, 0)
            XCTAssertNotNil(vm.state.errorMessage)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
    }

    func testDismissMessagesClearsFlags() {
        var state = FormState()
        FormReducer().reduce(action: .submitFailed("x"), state: &state)
        FormReducer().reduce(action: .clearMessages, state: &state)
        XCTAssertNil(state.errorMessage)
        XCTAssertNil(state.successMessage)
    }
}

final class LoginActionCreatorTests: XCTestCase {
    func testLoginSuccessEmitsNavigate() {
        let auth = AuthMockService(delay: 0, validPassword: "secret")
        let creator = LoginActionCreator(auth: auth)
        let vm = LoginViewModel(
            initialState: .init(),
            store: LoginStore(),
            reducer: LoginReducer(),
            actionCreator: creator
        )
        let exp = expectation(description: "nav")
        let bag = vm.onEvent.sink { output in
            if case .navigateHome(let user) = output {
                XCTAssertEqual(user, "ken")
                exp.fulfill()
            }
        }
        vm.send(.input(.usernameChanged("ken")))
        vm.send(.input(.passwordChanged("secret")))
        vm.send(.input(.tapLogin))
        wait(for: [exp], timeout: 2)
        XCTAssertTrue(vm.state.isLoggedIn)
        _ = bag
    }

    func testLoginFailure() {
        let auth = AuthMockService(delay: 0, validPassword: "secret")
        let creator = LoginActionCreator(auth: auth)
        let vm = LoginViewModel(
            initialState: .init(),
            store: LoginStore(),
            reducer: LoginReducer(),
            actionCreator: creator
        )
        let exp = expectation(description: "fail")
        vm.send(.input(.usernameChanged("ken")))
        vm.send(.input(.passwordChanged("wrong")))
        vm.send(.input(.tapLogin))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            XCTAssertFalse(vm.state.isLoggedIn)
            XCTAssertNotNil(vm.state.errorMessage)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testLogoutClearsSession() {
        let auth = AuthMockService(delay: 0, validPassword: "secret")
        let creator = LoginActionCreator(auth: auth)
        let vm = LoginViewModel(
            initialState: .init(),
            store: LoginStore(),
            reducer: LoginReducer(),
            actionCreator: creator
        )
        let loggedIn = expectation(description: "in")
        vm.send(.input(.usernameChanged("ken")))
        vm.send(.input(.passwordChanged("secret")))
        vm.send(.input(.tapLogin))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { loggedIn.fulfill() }
        wait(for: [loggedIn], timeout: 2)
        XCTAssertTrue(vm.state.isLoggedIn)

        let out = expectation(description: "out")
        vm.send(.input(.tapLogout))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertFalse(vm.state.isLoggedIn)
            XCTAssertEqual(vm.state.password, "")
            out.fulfill()
        }
        wait(for: [out], timeout: 1)
    }

    func testLoginRejectedWhenPasswordTooShort() {
        let auth = AuthMockService(delay: 0, validPassword: "secret")
        let creator = LoginActionCreator(auth: auth)
        let vm = LoginViewModel(
            initialState: .init(),
            store: LoginStore(),
            reducer: LoginReducer(),
            actionCreator: creator
        )
        let exp = expectation(description: "short")
        vm.send(.input(.usernameChanged("ken")))
        vm.send(.input(.passwordChanged("ab")))
        vm.send(.input(.tapLogin))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertFalse(vm.state.isLoggedIn)
            XCTAssertNotNil(vm.state.errorMessage)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
    }
}

final class SearchActionCreatorTests: XCTestCase {
    func testAppearLoadsCatalog() {
        let index = SearchMockIndex(delay: 0)
        let creator = SearchActionCreator(index: index)
        let vm = SearchViewModel(
            initialState: .init(),
            store: SearchStore(),
            reducer: SearchReducer(),
            actionCreator: creator
        )
        let exp = expectation(description: "catalog")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertFalse(vm.state.allItems.isEmpty)
            XCTAssertEqual(vm.state.results.count, vm.state.allItems.count)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testQueryFilters() {
        let index = SearchMockIndex(delay: 0)
        let creator = SearchActionCreator(index: index)
        let vm = SearchViewModel(
            initialState: .init(),
            store: SearchStore(),
            reducer: SearchReducer(),
            actionCreator: creator
        )
        let ready = expectation(description: "ready")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { ready.fulfill() }
        wait(for: [ready], timeout: 2)

        let exp = expectation(description: "filter")
        vm.send(.input(.queryChanged("login")))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertTrue(vm.state.results.allSatisfy {
                $0.title.lowercased().contains("login") || $0.tags.contains(where: { $0.contains("auth") || $0.contains("login") })
            })
            XCTAssertFalse(vm.state.results.isEmpty)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testClearQueryRestoresCatalog() {
        let index = SearchMockIndex(delay: 0)
        let creator = SearchActionCreator(index: index)
        let vm = SearchViewModel(
            initialState: .init(),
            store: SearchStore(),
            reducer: SearchReducer(),
            actionCreator: creator
        )
        let ready = expectation(description: "ready")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { ready.fulfill() }
        wait(for: [ready], timeout: 2)
        let total = vm.state.allItems.count

        vm.send(.input(.queryChanged("zzz-no-match")))
        let filtered = expectation(description: "filtered")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { filtered.fulfill() }
        wait(for: [filtered], timeout: 2)
        XCTAssertTrue(vm.state.results.isEmpty)

        vm.send(.input(.clearQuery))
        let cleared = expectation(description: "cleared")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertEqual(vm.state.query, "")
            XCTAssertEqual(vm.state.results.count, total)
            cleared.fulfill()
        }
        wait(for: [cleared], timeout: 2)
    }

    func testTapResultEmitsOpenOutput() {
        let index = SearchMockIndex(delay: 0)
        let creator = SearchActionCreator(index: index)
        let vm = SearchViewModel(
            initialState: .init(),
            store: SearchStore(),
            reducer: SearchReducer(),
            actionCreator: creator
        )
        let ready = expectation(description: "ready")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { ready.fulfill() }
        wait(for: [ready], timeout: 2)

        let exp = expectation(description: "open")
        let bag = vm.onEvent.sink { output in
            if case .openResult(let item) = output {
                XCTAssertEqual(item.id, "s1")
                exp.fulfill()
            }
        }
        vm.send(.input(.tapResult("s1")))
        wait(for: [exp], timeout: 2)
        _ = bag
    }
}

final class FeedMockRepositoryTests: XCTestCase {
    func testNormalPaginationBounds() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 10, totalItems: 25, delay: 0)
        let exp = expectation(description: "pages")
        exp.expectedFulfillmentCount = 3

        repo.fetch(page: 1) { result in
            let page = try! result.get()
            XCTAssertEqual(page.items.count, 10)
            XCTAssertTrue(page.hasMore)
            exp.fulfill()
        }
        repo.fetch(page: 2) { result in
            let page = try! result.get()
            XCTAssertEqual(page.items.count, 10)
            XCTAssertTrue(page.hasMore)
            exp.fulfill()
        }
        repo.fetch(page: 3) { result in
            let page = try! result.get()
            XCTAssertEqual(page.items.count, 5)
            XCTAssertFalse(page.hasMore)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 2)
    }

    func testEmptyAndErrorScenarios() {
        let empty = FeedMockRepository(scenario: .empty, delay: 0)
        let emptyExp = expectation(description: "empty")
        empty.fetch(page: 1) { result in
            let page = try! result.get()
            XCTAssertTrue(page.items.isEmpty)
            XCTAssertFalse(page.hasMore)
            emptyExp.fulfill()
        }

        let err = FeedMockRepository(scenario: .loadError, delay: 0)
        let errExp = expectation(description: "err")
        err.fetch(page: 1) { result in
            XCTAssertTrue(result.isFailure)
            errExp.fulfill()
        }
        wait(for: [emptyExp, errExp], timeout: 2)
    }
}

private extension Result {
    var isFailure: Bool {
        if case .failure = self { return true }
        return false
    }
}
