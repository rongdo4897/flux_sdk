import Foundation
import FluxSdk

struct DemoState: FluxState {
    var value: Int
    var label: String
    var flag: Bool

    init(value: Int = 0, label: String = "", flag: Bool = false) {
        self.value = value
        self.label = label
        self.flag = flag
    }
}

enum DemoAction: FluxAction {
    case setValue(Int)
    case setLabel(String)
    case setFlag(Bool)
    case bump
}

enum DemoEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case bump
        case setLabel(String)
        case noopIdentical
        case burst(Int)
        case asyncBump(delay: TimeInterval)
    }

    enum Output: Equatable {
        case render(DemoState)
        case ping(String)
        case flagged
    }

    var asInput: Input? {
        if case let .input(v) = self { return v }
        return nil
    }

    var asOutput: Output? {
        if case let .output(v) = self { return v }
        return nil
    }
}

struct DemoReducer: FluxReducer {
    typealias State = DemoState
    typealias Action = DemoAction

    init() {}

    func reduce(action: DemoAction, state: inout DemoState) {
        switch action {
        case .setValue(let value):
            state.value = value
        case .setLabel(let label):
            state.label = label
        case .setFlag(let flag):
            state.flag = flag
        case .bump:
            state.value += 1
        }
    }
}

final class DemoStore: FluxStore {
    typealias State = DemoState
    typealias Event = DemoEvent

    required init() {}

    var onEvent: ((DemoEvent.Output) -> Void)?
    private(set) var currentState = DemoState()
    private var last: DemoState?
    var acceptCount = 0

    func accept(state: DemoState) {
        acceptCount += 1
        let previous = last
        currentState = state
        last = state

        if previous != state {
            onEvent?(.render(state))
        }
        if state.label != previous?.label, !state.label.isEmpty {
            onEvent?(.ping(state.label))
        }
        if state.flag, previous?.flag != true {
            onEvent?(.flagged)
        }
    }
}

final class DemoActionCreator: FluxActionCreator {
    typealias State = DemoState
    typealias Action = DemoAction
    typealias Event = DemoEvent

    required init() {}

    var handledInputs: [DemoEvent.Input] = []

    func handle(
        input: DemoEvent.Input,
        currentState: DemoState,
        sendAction: @escaping (DemoAction) -> Void
    ) {
        handledInputs.append(input)
        switch input {
        case .appear:
            sendAction(.setLabel("appeared"))

        case .bump:
            sendAction(.bump)

        case .setLabel(let text):
            sendAction(.setLabel(text))

        case .noopIdentical:
            // Emit same logical state via redundant sets — ViewModel should skip equal publish.
            sendAction(.setValue(currentState.value))
            sendAction(.setLabel(currentState.label))

        case .burst(let count):
            for _ in 0..<count {
                sendAction(.bump)
            }

        case .asyncBump(let delay):
            sendAction(.setFlag(true))
            DispatchQueue.global().asyncAfter(deadline: .now() + delay) {
                sendAction(.bump)
                sendAction(.setFlag(false))
            }
        }
    }
}

typealias DemoViewModel = FluxViewModel<
    DemoState,
    DemoAction,
    DemoEvent,
    DemoStore,
    DemoReducer,
    DemoActionCreator
>
