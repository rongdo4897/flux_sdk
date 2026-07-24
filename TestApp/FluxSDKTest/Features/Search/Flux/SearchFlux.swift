import Foundation
import FluxSdk

struct SearchItem: Identifiable, Equatable, Hashable {
    let id: String
    let title: String
    let tags: [String]
}

struct SearchState: FluxState {
    var query: String = ""
    var allItems: [SearchItem] = []
    var results: [SearchItem] = []
    var isSearching: Bool = false
    var selectedID: String?
    var emptyHint: String = "Nhập từ khóa để lọc"

    init() {}
}

enum SearchAction: FluxAction {
    case setQuery(String)
    case setAll([SearchItem])
    case setResults([SearchItem])
    case setSearching(Bool)
    case select(String?)
}

enum SearchEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case queryChanged(String)
        case tapResult(String)
        case clearSelection
        case clearQuery
    }

    enum Output {
        case render(SearchState)
        case openResult(SearchItem)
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

struct SearchReducer: FluxReducer {
    typealias State = SearchState
    typealias Action = SearchAction

    init() {}

    func reduce(action: SearchAction, state: inout SearchState) {
        switch action {
        case .setQuery(let query):
            state.query = query
        case .setAll(let items):
            state.allItems = items
        case .setResults(let items):
            state.results = items
            state.emptyHint = items.isEmpty ? "Không có kết quả" : "\(items.count) kết quả"
        case .setSearching(let searching):
            state.isSearching = searching
        case .select(let id):
            state.selectedID = id
        }
    }
}

final class SearchStore: FluxStore {
    typealias State = SearchState
    typealias Event = SearchEvent

    required init() {}

    var onEvent: ((SearchEvent.Output) -> Void)?
    private(set) var currentState = SearchState()
    private var last: SearchState?

    func accept(state: SearchState) {
        let previous = last
        currentState = state
        last = state
        if previous != state {
            onEvent?(.render(state))
        }
        if let id = state.selectedID,
           id != previous?.selectedID,
           let item = state.results.first(where: { $0.id == id }) ?? state.allItems.first(where: { $0.id == id }) {
            onEvent?(.openResult(item))
        }
    }
}

protocol SearchIndexing {
    func defaultCatalog() -> [SearchItem]
    func filter(query: String, in items: [SearchItem], completion: @escaping ([SearchItem]) -> Void)
}

struct SearchMockIndex: SearchIndexing {
    var delay: TimeInterval

    init(delay: TimeInterval = 0.2) {
        self.delay = delay
    }

    func defaultCatalog() -> [SearchItem] {
        [
            .init(id: "s1", title: "Flux ViewModel", tags: ["sdk", "combine"]),
            .init(id: "s2", title: "UIKit Bind", tags: ["uikit", "onEvent"]),
            .init(id: "s3", title: "SwiftUI State", tags: ["swiftui", "published"]),
            .init(id: "s4", title: "Load More Feed", tags: ["feed", "paging"]),
            .init(id: "s5", title: "Login Auth", tags: ["auth", "async"]),
            .init(id: "s6", title: "Form Submit", tags: ["form", "validation"]),
            .init(id: "s7", title: "Counter Sync", tags: ["counter", "sync"]),
            .init(id: "s8", title: "Search Filter", tags: ["search", "query"]),
        ]
    }

    func filter(query: String, in items: [SearchItem], completion: @escaping ([SearchItem]) -> Void) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let delay = self.delay
        let work = {
            guard !trimmed.isEmpty else {
                completion(items)
                return
            }
            let filtered = items.filter { item in
                item.title.lowercased().contains(trimmed)
                    || item.tags.contains(where: { $0.lowercased().contains(trimmed) })
            }
            completion(filtered)
        }
        if delay <= 0 {
            DispatchQueue.global().async(execute: work)
        } else {
            DispatchQueue.global().asyncAfter(deadline: .now() + delay, execute: work)
        }
    }
}

final class SearchActionCreator: FluxActionCreator {
    typealias State = SearchState
    typealias Action = SearchAction
    typealias Event = SearchEvent

    private let index: SearchIndexing
    private var token = 0

    required convenience init() {
        self.init(index: SearchMockIndex())
    }

    init(index: SearchIndexing) {
        self.index = index
    }

    func handle(
        input: SearchEvent.Input,
        currentState: SearchState,
        sendAction: @escaping (SearchAction) -> Void
    ) {
        switch input {
        case .appear:
            let items = index.defaultCatalog()
            sendAction(.setAll(items))
            sendAction(.setResults(items))

        case .queryChanged(let query):
            sendAction(.setQuery(query))
            token += 1
            let current = token
            sendAction(.setSearching(true))
            let catalog = currentState.allItems.isEmpty ? index.defaultCatalog() : currentState.allItems
            index.filter(query: query, in: catalog) { [weak self] results in
                guard let self, current == self.token else { return }
                sendAction(.setResults(results))
                sendAction(.setSearching(false))
            }

        case .tapResult(let id):
            sendAction(.select(id))

        case .clearSelection:
            sendAction(.select(nil))

        case .clearQuery:
            sendAction(.setQuery(""))
            sendAction(.setResults(currentState.allItems))
            sendAction(.setSearching(false))
        }
    }
}

typealias SearchViewModel = FluxViewModel<
    SearchState,
    SearchAction,
    SearchEvent,
    SearchStore,
    SearchReducer,
    SearchActionCreator
>
