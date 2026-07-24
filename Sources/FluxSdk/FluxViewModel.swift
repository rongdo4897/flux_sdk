import Foundation
import Combine

public class FluxViewModel<
    S: FluxState,
    A: FluxAction,
    E: FluxEvent,
    Store: FluxStore,
    Reducer: FluxReducer,
    Creator: FluxActionCreator
>: ObservableObject
where
    Store.State == S, Store.Event == E,
    Reducer.State == S, Reducer.Action == A,
    Creator.State == S, Creator.Action == A, Creator.Event == E
{
    private let store: Store
    private let reducer: Reducer
    private let actionCreator: Creator

    /// SwiftUI observes this snapshot. Updated on the main queue after each `accept`.
    @Published public private(set) var state: S

    private let queue: DispatchQueue
    private let queueKey = DispatchSpecificKey<UInt8>()
    private let queueContext: UInt8 = 1

    /// One-shot outputs from Store (`onEvent`). Not replayed to new subscribers.
    private let eventSubject = PassthroughSubject<E.Output, Never>()

    /// Collected while `Store.accept` runs on the flux queue; flushed with the matching state publish.
    private var pendingOutputs: [E.Output] = []

    public var onEvent: AnyPublisher<E.Output, Never> {
        eventSubject.eraseToAnyPublisher()
    }

    /// Convenience: constructs Store / Reducer / ActionCreator via `init()`.
    public convenience init(initialState: S) {
        self.init(
            initialState: initialState,
            store: Store(),
            reducer: Reducer(),
            actionCreator: Creator()
        )
    }

    /// Dependency-injectable initializer for tests and custom wiring.
    public init(
        initialState: S,
        store: Store,
        reducer: Reducer,
        actionCreator: Creator
    ) {
        self.store = store
        self.reducer = reducer
        self.actionCreator = actionCreator
        self.state = initialState
        // Unique label so multiple view models do not share a serial queue.
        self.queue = DispatchQueue(label: "flux.viewmodel.queue.\(ObjectIdentifier(store))")
        self.queue.setSpecific(key: queueKey, value: queueContext)

        bindStore()
        enqueue { [weak self] in
            guard let self else { return }
            self.store.accept(state: initialState)
            self.publishStateAndOutputs()
        }
    }

    private var isOnFluxQueue: Bool {
        DispatchQueue.getSpecific(key: queueKey) == queueContext
    }

    /// Runs `work` immediately when already on the flux queue; otherwise async.
    private func enqueue(_ work: @escaping () -> Void) {
        if isOnFluxQueue {
            work()
        } else {
            queue.async(execute: work)
        }
    }

    private func bindStore() {
        store.onEvent = { [weak self] output in
            guard let self else { return }
            // `accept` is only invoked from this view model on the flux queue.
            self.pendingOutputs.append(output)
        }
    }

    /// Reads store state + pending outputs (flux queue), then assigns `@Published` and emits outputs on main.
    private func publishStateAndOutputs() {
        let snapshot = store.currentState
        let outputs = pendingOutputs
        pendingOutputs.removeAll(keepingCapacity: true)

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.state != snapshot {
                self.state = snapshot
            }
            for output in outputs {
                self.eventSubject.send(output)
            }
        }
    }

    /// Input from UI (UIKit / SwiftUI).
    public func send(_ event: E) {
        guard let input = event.asInput else { return }

        enqueue { [weak self] in
            guard let self else { return }

            let snapshot = self.store.currentState

            self.actionCreator.handle(input: input, currentState: snapshot) { [weak self] action in
                guard let self else { return }

                self.enqueue {
                    var newState = self.store.currentState
                    self.reducer.reduce(action: action, state: &newState)
                    self.store.accept(state: newState)
                    self.publishStateAndOutputs()
                }
            }
        }
    }
}
