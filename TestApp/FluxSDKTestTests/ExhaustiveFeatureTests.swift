import XCTest
@testable import FluxSDKTest

// MARK: - Exhaustive coverage for new features + remaining input paths

final class TodoFluxTests: XCTestCase {
    private func makeVM() -> TodoViewModel {
        TodoViewModel(initialState: .init())
    }

    private func settle(_ seconds: TimeInterval = 0.15) {
        let exp = expectation(description: "settle")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { exp.fulfill() }
        wait(for: [exp], timeout: seconds + 1)
    }

    func testAllReducerActions() {
        var state = TodoState()
        let reducer = TodoReducer()
        reducer.reduce(action: .setDraft("a"), state: &state)
        XCTAssertEqual(state.draft, "a")
        reducer.reduce(action: .setFilter(.done), state: &state)
        XCTAssertEqual(state.filter, .done)
        reducer.reduce(action: .setItems([.init(id: "1", title: "t", isDone: true)]), state: &state)
        XCTAssertEqual(state.items.count, 1)
        reducer.reduce(action: .setMessage("m"), state: &state)
        XCTAssertEqual(state.lastMessage, "m")
        reducer.reduce(action: .setMessage(nil), state: &state)
        XCTAssertNil(state.lastMessage)
    }

    func testAllInputs_appearAddToggleFilterDeleteClearDismiss() {
        let vm = makeVM()
        vm.send(.input(.appear))
        settle()
        XCTAssertEqual(vm.state.items.count, 2)

        vm.send(.input(.draftChanged("")))
        vm.send(.input(.add))
        settle()
        XCTAssertEqual(vm.state.lastMessage, "Draft trống — không thêm được.")

        vm.send(.input(.draftChanged("  New task  ")))
        vm.send(.input(.add))
        settle()
        XCTAssertTrue(vm.state.items.contains(where: { $0.title == "New task" }))
        XCTAssertEqual(vm.state.draft, "")

        let id = vm.state.items.first!.id
        let wasDone = vm.state.items.first!.isDone
        vm.send(.input(.toggle(id)))
        settle()
        XCTAssertEqual(vm.state.items.first(where: { $0.id == id })?.isDone, !wasDone)

        vm.send(.input(.setFilter(.done)))
        settle()
        XCTAssertEqual(vm.state.filter, .done)
        XCTAssertTrue(vm.state.visibleItems.allSatisfy(\.isDone))

        vm.send(.input(.setFilter(.active)))
        settle()
        XCTAssertTrue(vm.state.visibleItems.allSatisfy { !$0.isDone })

        vm.send(.input(.setFilter(.all)))
        settle()

        let before = vm.state.items.count
        vm.send(.input(.clearCompleted))
        settle()
        XCTAssertLessThan(vm.state.items.count, before)
        XCTAssertTrue(vm.state.lastMessage?.hasPrefix("Cleared ") == true)

        if let remaining = vm.state.items.first?.id {
            vm.send(.input(.delete(remaining)))
            settle()
            XCTAssertFalse(vm.state.items.contains(where: { $0.id == remaining }))
        }

        vm.send(.input(.dismissMessage))
        settle()
        XCTAssertNil(vm.state.lastMessage)
    }

    func testToggleUnknownIDNoCrash() {
        let vm = makeVM()
        vm.send(.input(.appear))
        settle()
        let count = vm.state.items.count
        vm.send(.input(.toggle("missing")))
        settle(0.1)
        XCTAssertEqual(vm.state.items.count, count)
    }
}

final class SettingsFluxTests: XCTestCase {
    private func settle(_ seconds: TimeInterval = 0.12) {
        let exp = expectation(description: "settle")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { exp.fulfill() }
        wait(for: [exp], timeout: seconds + 1)
    }

    func testAllReducerActions() {
        var state = SettingsState()
        let reducer = SettingsReducer()
        reducer.reduce(action: .setNotifications(false), state: &state)
        XCTAssertFalse(state.notificationsEnabled)
        reducer.reduce(action: .setAnalytics(true), state: &state)
        XCTAssertTrue(state.analyticsEnabled)
        reducer.reduce(action: .setTheme(.dark), state: &state)
        XCTAssertEqual(state.theme, .dark)
        reducer.reduce(action: .setFontScale(200), state: &state)
        XCTAssertEqual(state.fontScale, 150)
        reducer.reduce(action: .setFontScale(10), state: &state)
        XCTAssertEqual(state.fontScale, 75)
        reducer.reduce(action: .setLastAction("x"), state: &state)
        XCTAssertEqual(state.lastAction, "x")
        reducer.reduce(action: .resetAll, state: &state)
        XCTAssertEqual(state.theme, .system)
        XCTAssertEqual(state.lastAction, "reset")
    }

    func testAllInputs() {
        let vm = SettingsViewModel(initialState: .init())
        vm.send(.input(.appear))
        settle()
        XCTAssertEqual(vm.state.lastAction, "appear")

        let noti = vm.state.notificationsEnabled
        vm.send(.input(.toggleNotifications))
        settle()
        XCTAssertEqual(vm.state.notificationsEnabled, !noti)

        let analytics = vm.state.analyticsEnabled
        vm.send(.input(.toggleAnalytics))
        settle()
        XCTAssertEqual(vm.state.analyticsEnabled, !analytics)

        for theme in AppTheme.allCases {
            vm.send(.input(.selectTheme(theme)))
            settle(0.08)
            XCTAssertEqual(vm.state.theme, theme)
        }

        vm.send(.input(.fontScaleChanged(120)))
        settle()
        XCTAssertEqual(vm.state.fontScale, 120)

        let exp = expectation(description: "reset")
        let bag = vm.onEvent.sink { output in
            if case .didReset = output { exp.fulfill() }
        }
        vm.send(.input(.reset))
        wait(for: [exp], timeout: 2)
        XCTAssertEqual(vm.state.lastAction, "reset")
        XCTAssertTrue(vm.state.notificationsEnabled)
        _ = bag
    }
}

final class WizardFluxTests: XCTestCase {
    private func settle(_ seconds: TimeInterval = 0.12) {
        let exp = expectation(description: "settle")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { exp.fulfill() }
        wait(for: [exp], timeout: seconds + 1)
    }

    func testAllReducerActions() {
        var state = WizardState()
        let reducer = WizardReducer()
        reducer.reduce(action: .setName("A"), state: &state)
        reducer.reduce(action: .setEmail("a@b.c"), state: &state)
        reducer.reduce(action: .setAcceptedTerms(true), state: &state)
        reducer.reduce(action: .setStep(2), state: &state)
        reducer.reduce(action: .setError("e"), state: &state)
        reducer.reduce(action: .setFinished(true), state: &state)
        XCTAssertEqual(state.name, "A")
        XCTAssertEqual(state.email, "a@b.c")
        XCTAssertTrue(state.acceptedTerms)
        XCTAssertEqual(state.stepIndex, 2)
        XCTAssertEqual(state.errorMessage, "e")
        XCTAssertTrue(state.isFinished)
    }

    func testHappyPathAndRestart() {
        let vm = WizardViewModel(initialState: .init())
        vm.send(.input(.appear))
        settle(0.08)

        vm.send(.input(.next))
        settle()
        XCTAssertNotNil(vm.state.errorMessage)

        vm.send(.input(.nameChanged("Ken")))
        vm.send(.input(.next))
        settle()
        XCTAssertEqual(vm.state.stepIndex, 1)

        vm.send(.input(.emailChanged("bad")))
        vm.send(.input(.next))
        settle()
        XCTAssertNotNil(vm.state.errorMessage)

        vm.send(.input(.emailChanged("ken@example.com")))
        vm.send(.input(.next))
        settle()
        XCTAssertEqual(vm.state.stepIndex, 2)

        vm.send(.input(.finish))
        settle()
        XCTAssertNotNil(vm.state.errorMessage)

        vm.send(.input(.toggleTerms))
        settle()
        XCTAssertTrue(vm.state.acceptedTerms)

        let done = expectation(description: "completed")
        let bag = vm.onEvent.sink { output in
            if case .completed(let name, let email) = output {
                XCTAssertEqual(name, "Ken")
                XCTAssertEqual(email, "ken@example.com")
                done.fulfill()
            }
        }
        vm.send(.input(.finish))
        wait(for: [done], timeout: 2)
        XCTAssertTrue(vm.state.isFinished)
        _ = bag

        vm.send(.input(.restart))
        settle()
        XCTAssertEqual(vm.state.stepIndex, 0)
        XCTAssertFalse(vm.state.isFinished)
        XCTAssertEqual(vm.state.name, "")
    }

    func testSkipEmailAndBack() {
        let vm = WizardViewModel(initialState: .init())
        vm.send(.input(.nameChanged("A")))
        vm.send(.input(.next))
        settle()
        XCTAssertEqual(vm.state.stepIndex, 1)

        vm.send(.input(.skip))
        settle()
        XCTAssertEqual(vm.state.stepIndex, 2)
        XCTAssertEqual(vm.state.email, "")

        vm.send(.input(.back))
        settle()
        XCTAssertEqual(vm.state.stepIndex, 1)

        // Skip not allowed on other steps
        vm.send(.input(.back))
        settle()
        vm.send(.input(.skip))
        settle()
        XCTAssertNotNil(vm.state.errorMessage)
    }

    func testBackIgnoredOnFirstStep() {
        let vm = WizardViewModel(initialState: .init())
        vm.send(.input(.back))
        settle(0.1)
        XCTAssertEqual(vm.state.stepIndex, 0)
    }
}

final class RemainingCoverageTests: XCTestCase {
    private func settle(_ seconds: TimeInterval = 0.15) {
        let exp = expectation(description: "settle")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { exp.fulfill() }
        wait(for: [exp], timeout: seconds + 1)
    }

    func testFeedReducerAllActions() {
        var state = FeedState()
        let reducer = FeedReducer()
        reducer.reduce(action: .setScenario(.empty), state: &state)
        reducer.reduce(action: .setPhase(.refreshing), state: &state)
        reducer.reduce(action: .setLastAction("x"), state: &state)
        reducer.reduce(action: .setStatus("s"), state: &state)
        reducer.reduce(action: .clearError, state: &state)
        reducer.reduce(action: .showToast("t"), state: &state)
        reducer.reduce(
            action: .selectItem(FeedItem(id: "1", title: "a", subtitle: "b")),
            state: &state
        )
        XCTAssertEqual(state.scenario, .empty)
        XCTAssertEqual(state.phase, .refreshing)
        XCTAssertEqual(state.toastMessage, "t")
        XCTAssertEqual(state.selectedItem?.id, "1")
    }

    func testFormNoteAppearDismiss() {
        let service = FormMockService(delay: 0, shouldFail: false)
        let vm = FormViewModel(
            initialState: .init(),
            store: FormStore(),
            reducer: FormReducer(),
            actionCreator: FormActionCreator(service: service)
        )
        vm.send(.input(.appear))
        vm.send(.input(.noteChanged("n")))
        vm.send(.input(.titleChanged("t")))
        settle()
        XCTAssertEqual(vm.state.note, "n")
        vm.send(.input(.tapSubmit))
        settle(0.25)
        XCTAssertNotNil(vm.state.successMessage)
        vm.send(.input(.dismissMessages))
        settle()
        XCTAssertNil(vm.state.successMessage)
        XCTAssertNil(vm.state.errorMessage)
    }

    func testLoginAppearAndToastOutput() {
        let auth = AuthMockService(delay: 0, validPassword: "secret")
        let vm = LoginViewModel(
            initialState: .init(),
            store: LoginStore(),
            reducer: LoginReducer(),
            actionCreator: LoginActionCreator(auth: auth)
        )
        vm.send(.input(.appear))
        let toast = expectation(description: "toast")
        let bag = vm.onEvent.sink { output in
            if case .showToast = output { toast.fulfill() }
        }
        vm.send(.input(.usernameChanged("u")))
        vm.send(.input(.passwordChanged("secret")))
        vm.send(.input(.tapLogin))
        wait(for: [toast], timeout: 2)
        _ = bag
    }

    func testSearchClearSelection() {
        let vm = SearchViewModel(
            initialState: .init(),
            store: SearchStore(),
            reducer: SearchReducer(),
            actionCreator: SearchActionCreator(index: SearchMockIndex(delay: 0))
        )
        vm.send(.input(.appear))
        settle()
        vm.send(.input(.tapResult("s1")))
        settle()
        XCTAssertEqual(vm.state.selectedID, "s1")
        vm.send(.input(.clearSelection))
        settle()
        XCTAssertNil(vm.state.selectedID)
    }

    func testCounterAppearAndStepClamp() {
        let vm = CounterViewModel(initialState: .init())
        vm.send(.input(.appear))
        settle()
        XCTAssertEqual(vm.state.lastOp, "appear")
        vm.send(.input(.stepChanged(0)))
        settle()
        XCTAssertEqual(vm.state.step, 1)
    }

    func testLoadMoreGuardsWhenBusyOrNoMore() {
        let repo = FeedMockRepository(scenario: .normal, pageSize: 5, totalItems: 5, delay: 0)
        let vm = FeedViewModel(
            initialState: .init(),
            store: FeedStore(),
            reducer: FeedReducer(),
            actionCreator: FeedActionCreator(repository: repo)
        )
        vm.send(.input(.appear))
        settle(0.25)
        XCTAssertFalse(vm.state.hasMore)
        let count = vm.state.items.count
        vm.send(.input(.loadMore))
        settle(0.2)
        XCTAssertEqual(vm.state.items.count, count)
    }
}
