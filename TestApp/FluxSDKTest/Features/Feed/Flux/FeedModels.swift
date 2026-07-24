import Foundation

enum FeedDemoScenario: String, CaseIterable, Equatable {
    case normal
    case empty
    case loadError
    case loadMoreError

    var title: String {
        switch self {
        case .normal: return "Normal (có phân trang)"
        case .empty: return "Empty (0 item)"
        case .loadError: return "Error khi load"
        case .loadMoreError: return "Error khi load more"
        }
    }
}

struct FeedItem: Identifiable, Equatable, Hashable {
    let id: String
    let title: String
    let subtitle: String
}

enum FeedLoadPhase: Equatable {
    case idle
    case loading
    case refreshing
    case loadingMore
}
