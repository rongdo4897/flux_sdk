import Foundation
import FluxSdk

struct FormState: FluxState {
    var title: String = ""
    var note: String = ""
    var isLoading: Bool = false
    var errorMessage: String?
    var successMessage: String?
    var submitCount: Int = 0

    var canSubmit: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading }

    init() {}
}

enum FormAction: FluxAction {
    case setTitle(String)
    case setNote(String)
    case setLoading(Bool)
    case submitSucceeded(String)
    case submitFailed(String)
    case clearMessages
}

enum FormEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case titleChanged(String)
        case noteChanged(String)
        case tapSubmit
        case dismissMessages
    }

    enum Output {
        case render(FormState)
        case showSuccess(String)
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

struct FormReducer: FluxReducer {
    typealias State = FormState
    typealias Action = FormAction

    init() {}

    func reduce(action: FormAction, state: inout FormState) {
        switch action {
        case .setTitle(let text):
            state.title = text
            state.errorMessage = nil
        case .setNote(let text):
            state.note = text
        case .setLoading(let loading):
            state.isLoading = loading
        case .submitSucceeded(let message):
            state.isLoading = false
            state.errorMessage = nil
            state.successMessage = message
            state.submitCount += 1
        case .submitFailed(let message):
            state.isLoading = false
            state.errorMessage = message
            state.successMessage = nil
        case .clearMessages:
            state.errorMessage = nil
            state.successMessage = nil
        }
    }
}

final class FormStore: FluxStore {
    typealias State = FormState
    typealias Event = FormEvent

    required init() {}

    var onEvent: ((FormEvent.Output) -> Void)?
    private(set) var currentState = FormState()
    private var last: FormState?

    func accept(state: FormState) {
        let previous = last
        currentState = state
        last = state
        if previous != state {
            onEvent?(.render(state))
        }
        if let success = state.successMessage, success != previous?.successMessage {
            onEvent?(.showSuccess(success))
        }
    }
}

protocol FormSubmitting {
    func submit(title: String, note: String, completion: @escaping (Result<String, Error>) -> Void)
}

struct FormMockService: FormSubmitting {
    var delay: TimeInterval
    var shouldFail: Bool

    init(delay: TimeInterval = 0.4, shouldFail: Bool = false) {
        self.delay = delay
        self.shouldFail = shouldFail
    }

    enum ServiceError: LocalizedError {
        case rejected
        var errorDescription: String? { "Gửi thất bại (mock)." }
    }

    func submit(title: String, note: String, completion: @escaping (Result<String, Error>) -> Void) {
        let fail = shouldFail
        let delay = self.delay
        let work = {
            if fail {
                completion(.failure(ServiceError.rejected))
            } else {
                completion(.success("Đã gửi “\(title)” (\(note.isEmpty ? "không ghi chú" : "có ghi chú"))"))
            }
        }
        if delay <= 0 {
            DispatchQueue.global().async(execute: work)
        } else {
            DispatchQueue.global().asyncAfter(deadline: .now() + delay, execute: work)
        }
    }
}

final class FormActionCreator: FluxActionCreator {
    typealias State = FormState
    typealias Action = FormAction
    typealias Event = FormEvent

    private let service: FormSubmitting

    required convenience init() {
        self.init(service: FormMockService())
    }

    init(service: FormSubmitting) {
        self.service = service
    }

    func handle(
        input: FormEvent.Input,
        currentState: FormState,
        sendAction: @escaping (FormAction) -> Void
    ) {
        switch input {
        case .appear:
            break
        case .titleChanged(let text):
            sendAction(.setTitle(text))
        case .noteChanged(let text):
            sendAction(.setNote(text))
        case .tapSubmit:
            guard currentState.canSubmit else {
                sendAction(.submitFailed("Tiêu đề không được để trống."))
                return
            }
            sendAction(.setLoading(true))
            sendAction(.clearMessages)
            let title = currentState.title
            let note = currentState.note
            service.submit(title: title, note: note) { result in
                switch result {
                case .success(let message):
                    sendAction(.submitSucceeded(message))
                case .failure(let error):
                    sendAction(.submitFailed(error.localizedDescription))
                }
            }
        case .dismissMessages:
            sendAction(.clearMessages)
        }
    }
}

typealias FormViewModel = FluxViewModel<
    FormState,
    FormAction,
    FormEvent,
    FormStore,
    FormReducer,
    FormActionCreator
>
