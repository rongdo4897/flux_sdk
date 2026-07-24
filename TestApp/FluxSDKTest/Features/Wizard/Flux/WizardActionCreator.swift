import Foundation
import FluxSdk

final class WizardActionCreator: FluxActionCreator {
    typealias State = WizardState
    typealias Action = WizardAction
    typealias Event = WizardEvent

    required init() {}

    func handle(
        input: WizardEvent.Input,
        currentState: WizardState,
        sendAction: @escaping (WizardAction) -> Void
    ) {
        switch input {
        case .appear:
            break

        case .nameChanged(let value):
            sendAction(.setName(value))

        case .emailChanged(let value):
            sendAction(.setEmail(value))

        case .toggleTerms:
            sendAction(.setAcceptedTerms(!currentState.acceptedTerms))

        case .next:
            if let error = validationError(for: currentState) {
                sendAction(.setError(error))
                return
            }
            sendAction(.setError(nil))
            sendAction(.setStep(currentState.stepIndex + 1))

        case .back:
            guard currentState.canGoBack else { return }
            sendAction(.setError(nil))
            sendAction(.setStep(currentState.stepIndex - 1))

        case .skip:
            // Skip only allowed on email step (index 1) for demo.
            guard currentState.stepIndex == 1 else {
                sendAction(.setError("Chỉ skip được ở bước Email."))
                return
            }
            sendAction(.setEmail(""))
            sendAction(.setError(nil))
            sendAction(.setStep(2))

        case .finish:
            if let error = validationError(for: currentState) {
                sendAction(.setError(error))
                return
            }
            sendAction(.setFinished(true))
            sendAction(.setStep(currentState.stepCount - 1))

        case .restart:
            sendAction(.setName(""))
            sendAction(.setEmail(""))
            sendAction(.setAcceptedTerms(false))
            sendAction(.setFinished(false))
            sendAction(.setError(nil))
            sendAction(.setStep(0))
        }
    }

    private func validationError(for state: WizardState) -> String? {
        switch state.stepIndex {
        case 0:
            return state.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "Nhập tên trước khi tiếp tục."
                : nil
        case 1:
            let email = state.email.trimmingCharacters(in: .whitespacesAndNewlines)
            if email.isEmpty { return "Nhập email hoặc Skip." }
            return email.contains("@") ? nil : "Email không hợp lệ."
        case 2:
            return state.acceptedTerms ? nil : "Cần chấp nhận điều khoản."
        default:
            return nil
        }
    }
}
