import Foundation
import FluxSdk

struct TodoItem: Identifiable, Equatable, Hashable {
    let id: String
    var title: String
    var isDone: Bool
}

struct TodoState: FluxState {
    var items: [TodoItem] = []
    var draft: String = ""
    var filter: TodoFilter = .all
    var lastMessage: String?

    var visibleItems: [TodoItem] {
        switch filter {
        case .all: return items
        case .active: return items.filter { !$0.isDone }
        case .done: return items.filter(\.isDone)
        }
    }

    var canAdd: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var doneCount: Int { items.filter(\.isDone).count }

    init() {}
}

enum TodoFilter: String, CaseIterable, Equatable {
    case all
    case active
    case done

    var title: String {
        switch self {
        case .all: return "Tất cả"
        case .active: return "Active"
        case .done: return "Done"
        }
    }
}
