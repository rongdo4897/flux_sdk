import Foundation
import FluxSdk

struct FeedState: FluxState, Equatable {
    var items: [FeedItem] = []
    var page: Int = 0
    var hasMore: Bool = true
    var phase: FeedLoadPhase = .idle
    var errorMessage: String?
    var selectedItem: FeedItem?
    var toastMessage: String?
    var scenario: FeedDemoScenario = .normal
    var lastActionLabel: String = "—"
    var statusLine: String = "Chưa tải"

    var isInitialLoading: Bool {
        phase == .loading && items.isEmpty
    }

    var isEmptyContent: Bool {
        items.isEmpty && phase == .idle && errorMessage == nil
    }

    var showsError: Bool {
        errorMessage != nil && items.isEmpty
    }

    init() {}
}
