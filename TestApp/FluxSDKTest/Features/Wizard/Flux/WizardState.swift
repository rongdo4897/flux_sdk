import Foundation
import FluxSdk

struct WizardState: FluxState {
    var stepIndex: Int = 0
    var name: String = ""
    var email: String = ""
    var acceptedTerms: Bool = false
    var isFinished: Bool = false
    var errorMessage: String?

    static let stepTitles = ["Tên", "Email", "Điều khoản", "Hoàn tất"]

    var stepCount: Int { Self.stepTitles.count }
    var stepTitle: String { Self.stepTitles[min(stepIndex, stepCount - 1)] }
    var canGoBack: Bool { stepIndex > 0 && !isFinished }
    var isLastContentStep: Bool { stepIndex == stepCount - 2 }

    init() {}
}
