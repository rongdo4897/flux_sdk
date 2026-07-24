import Combine
import FluxSdk
import XCTest

final class FluxViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func testConvenienceInitSeedsState() {
        let vm = DemoViewModel(initialState: .init(value: 7, label: "seed"))
        let exp = expectation(description: "queue flush")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { exp.fulfill() }
        wait(for: [exp], timeout: 1)
        XCTAssertEqual(vm.state.value, 7)
        XCTAssertEqual(vm.state.label, "seed")
    }

    func testDIInitUsesInjectedActionCreator() {
        let creator = DemoActionCreator()
        let vm = DemoViewModel(
            initialState: .init(),
            store: DemoStore(),
            reducer: DemoReducer(),
            actionCreator: creator
        )
        let exp = expectation(description: "handled")
        vm.send(.input(.appear))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            XCTAssertFalse(creator.handledInputs.isEmpty)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
    }

    func testSendIgnoresOutputEvents() {
        let creator = DemoActionCreator()
        let vm = DemoViewModel(
            initialState: .init(),
            store: DemoStore(),
            reducer: DemoReducer(),
            actionCreator: creator
        )
        vm.send(.output(.ping("x")))
        let exp = expectation(description: "no handle")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            XCTAssertTrue(creator.handledInputs.isEmpty)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
    }

    func testSendBumpUpdatesPublishedState() {
        let vm = DemoViewModel(initialState: .init(value: 0))
        let exp = expectation(description: "state")
        vm.$state
            .dropFirst()
            .filter { $0.value == 1 }
            .first()
            .sink { _ in exp.fulfill() }
            .store(in: &cancellables)
        vm.send(.input(.bump))
        wait(for: [exp], timeout: 1)
        XCTAssertEqual(vm.state.value, 1)
    }

    func testBurstSendActionComposesSynchronouslyOnFluxQueue() {
        let vm = DemoViewModel(initialState: .init(value: 0))
        let exp = expectation(description: "burst")
        vm.send(.input(.burst(5)))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            XCTAssertEqual(vm.state.value, 5)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
    }

    func testAsyncActionCreatorSideEffect() {
        let vm = DemoViewModel(initialState: .init(value: 0))
        let exp = expectation(description: "async")
        vm.send(.input(.asyncBump(delay: 0.05)))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            XCTAssertEqual(vm.state.value, 1)
            XCTAssertFalse(vm.state.flag)
            exp.fulfill()
        }
        wait(for: [exp], timeout: 1)
    }

    func testOnEventPassthroughDoesNotReplayToNewSubscriber() {
        let vm = DemoViewModel(initialState: .init())
        let first = expectation(description: "first ping")
        var firstOutputs: [DemoEvent.Output] = []

        vm.onEvent
            .sink { output in
                firstOutputs.append(output)
                if case .ping = output { first.fulfill() }
            }
            .store(in: &cancellables)

        vm.send(.input(.setLabel("hello")))
        wait(for: [first], timeout: 1)
        XCTAssertTrue(firstOutputs.contains(.ping("hello")))

        // New subscriber must NOT replay previous ping.
        let second = expectation(description: "no replay")
        second.isInverted = true
        var secondOutputs: [DemoEvent.Output] = []
        vm.onEvent
            .sink { output in
                secondOutputs.append(output)
                second.fulfill()
            }
            .store(in: &cancellables)

        wait(for: [second], timeout: 0.2)
        XCTAssertTrue(secondOutputs.isEmpty)
    }

    func testStoreOutputsFlushWithStateOnMain() {
        let vm = DemoViewModel(initialState: .init())
        let exp = expectation(description: "flagged")
        var sawFlag = false
        vm.onEvent
            .sink { output in
                if case .flagged = output {
                    sawFlag = true
                    XCTAssertTrue(Thread.isMainThread)
                    exp.fulfill()
                }
            }
            .store(in: &cancellables)

        vm.send(.input(.asyncBump(delay: 0.01)))
        wait(for: [exp], timeout: 1)
        XCTAssertTrue(sawFlag)
    }

    func testEquatableSkipsRedundantPublishedEmission() {
        let vm = DemoViewModel(initialState: .init(value: 3, label: "same"))
        let ready = expectation(description: "ready")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { ready.fulfill() }
        wait(for: [ready], timeout: 1)

        var publishCount = 0
        vm.$state
            .sink { _ in publishCount += 1 }
            .store(in: &cancellables)

        let baseline = publishCount
        vm.send(.input(.noopIdentical))

        let exp = expectation(description: "settled")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { exp.fulfill() }
        wait(for: [exp], timeout: 1)

        // No additional distinct state → no extra @Published assignments beyond sink's initial.
        XCTAssertEqual(publishCount, baseline)
    }

    func testMultipleOutputsOrderingFromSingleAccept() {
        let store = DemoStore()
        let vm = DemoViewModel(
            initialState: .init(),
            store: store,
            reducer: DemoReducer(),
            actionCreator: DemoActionCreator()
        )

        var outputs: [DemoEvent.Output] = []
        let exp = expectation(description: "outputs")
        vm.onEvent
            .sink { output in
                outputs.append(output)
                if outputs.contains(where: { if case .ping = $0 { return true }; return false }) {
                    exp.fulfill()
                }
            }
            .store(in: &cancellables)

        vm.send(.input(.setLabel("ordered")))
        wait(for: [exp], timeout: 1)

        // render then ping (Store emits render on change, then ping for label)
        XCTAssertGreaterThanOrEqual(outputs.count, 2)
        if case .render = outputs[0] {} else { XCTFail("expected render first, got \(outputs[0])") }
        XCTAssertTrue(outputs.contains(.ping("ordered")))
    }

    func testIndependentViewModelsDoNotShareState() {
        let a = DemoViewModel(initialState: .init(value: 1))
        let b = DemoViewModel(initialState: .init(value: 100))
        a.send(.input(.bump))
        b.send(.input(.bump))
        let exp = expectation(description: "settle")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { exp.fulfill() }
        wait(for: [exp], timeout: 1)
        XCTAssertEqual(a.state.value, 2)
        XCTAssertEqual(b.state.value, 101)
    }
}

final class FluxReducerTests: XCTestCase {
    func testReduceMutatesInPlace() {
        var state = DemoState(value: 1)
        DemoReducer().reduce(action: .bump, state: &state)
        XCTAssertEqual(state.value, 2)
    }

    func testReduceHelperReturnsNewState() {
        let next = DemoReducer().reduce(action: .setLabel("x"), currentState: .init())
        XCTAssertEqual(next.label, "x")
    }
}

final class FluxEventTests: XCTestCase {
    func testAsInputAsOutput() {
        let input = DemoEvent.input(.bump)
        XCTAssertNotNil(input.asInput)
        XCTAssertNil(input.asOutput)

        let output = DemoEvent.output(.flagged)
        XCTAssertNil(output.asInput)
        XCTAssertEqual(output.asOutput, .flagged)
    }
}
