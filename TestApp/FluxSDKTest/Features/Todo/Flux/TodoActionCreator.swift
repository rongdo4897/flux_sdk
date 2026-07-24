import Foundation
import FluxSdk

final class TodoActionCreator: FluxActionCreator {
    typealias State = TodoState
    typealias Action = TodoAction
    typealias Event = TodoEvent

    required init() {}

    private var seed = 0

    func handle(
        input: TodoEvent.Input,
        currentState: TodoState,
        sendAction: @escaping (TodoAction) -> Void
    ) {
        switch input {
        case .appear:
            if currentState.items.isEmpty {
                sendAction(.setItems([
                    TodoItem(id: "seed-1", title: "Khám phá FluxSdk", isDone: false),
                    TodoItem(id: "seed-2", title: "Viết unit test", isDone: true),
                ]))
            }

        case .draftChanged(let text):
            sendAction(.setDraft(text))

        case .add:
            let title = currentState.draft.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else {
                sendAction(.setMessage("Draft trống — không thêm được."))
                return
            }
            seed += 1
            var items = currentState.items
            let item = TodoItem(id: "todo-\(seed)-\(items.count + 1)", title: title, isDone: false)
            items.append(item)
            sendAction(.setItems(items))
            sendAction(.setDraft(""))
            sendAction(.setMessage("Đã thêm: \(title)"))

        case .toggle(let id):
            var items = currentState.items
            guard let index = items.firstIndex(where: { $0.id == id }) else { return }
            items[index].isDone.toggle()
            sendAction(.setItems(items))

        case .delete(let id):
            let items = currentState.items.filter { $0.id != id }
            sendAction(.setItems(items))
            sendAction(.setMessage("Đã xóa \(id)"))

        case .clearCompleted:
            let before = currentState.items.count
            let items = currentState.items.filter { !$0.isDone }
            let removed = before - items.count
            sendAction(.setItems(items))
            sendAction(.setMessage("Cleared \(removed) items"))

        case .setFilter(let filter):
            sendAction(.setFilter(filter))

        case .dismissMessage:
            sendAction(.setMessage(nil))
        }
    }
}
