import Foundation
import FluxSdk

enum TodoAction: FluxAction {
    case setDraft(String)
    case setFilter(TodoFilter)
    case setItems([TodoItem])
    case setMessage(String?)
}
