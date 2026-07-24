import Foundation

protocol FeedServing: AnyObject {
    var scenario: FeedDemoScenario { get set }
    func fetch(page: Int, completion: @escaping (Result<FeedMockRepository.PageResult, Error>) -> Void)
}

/// Mock paginated API used by FeedActionCreator.
final class FeedMockRepository: FeedServing {
    static let shared = FeedMockRepository()

    var scenario: FeedDemoScenario
    var pageSize: Int
    var totalItems: Int
    var delay: TimeInterval

    init(
        scenario: FeedDemoScenario = .normal,
        pageSize: Int = 15,
        totalItems: Int = 47,
        delay: TimeInterval = 0.55
    ) {
        self.scenario = scenario
        self.pageSize = pageSize
        self.totalItems = totalItems
        self.delay = delay
    }

    struct PageResult: Equatable {
        let items: [FeedItem]
        let page: Int
        let hasMore: Bool
    }

    enum FetchError: LocalizedError, Equatable {
        case loadFailed
        case loadMoreFailed

        var errorDescription: String? {
            switch self {
            case .loadFailed: return "Không tải được danh sách (mock error)."
            case .loadMoreFailed: return "Không tải thêm được trang tiếp (mock error)."
            }
        }
    }

    func fetch(page: Int, completion: @escaping (Result<PageResult, Error>) -> Void) {
        let scenario = self.scenario
        let pageSize = self.pageSize
        let totalItems = self.totalItems
        let delay = self.delay

        let work = {
            switch scenario {
            case .empty:
                completion(.success(PageResult(items: [], page: 1, hasMore: false)))

            case .loadError:
                if page <= 1 {
                    completion(.failure(FetchError.loadFailed))
                } else {
                    completion(.failure(FetchError.loadMoreFailed))
                }

            case .loadMoreError:
                if page <= 1 {
                    let items = Self.makeItems(page: 1, pageSize: pageSize, totalItems: totalItems)
                    completion(.success(PageResult(items: items, page: 1, hasMore: true)))
                } else {
                    completion(.failure(FetchError.loadMoreFailed))
                }

            case .normal:
                let items = Self.makeItems(page: page, pageSize: pageSize, totalItems: totalItems)
                let loaded = (page - 1) * pageSize + items.count
                let hasMore = loaded < totalItems
                completion(.success(PageResult(items: items, page: page, hasMore: hasMore)))
            }
        }

        if delay <= 0 {
            DispatchQueue.global(qos: .userInitiated).async(execute: work)
        } else {
            DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + delay, execute: work)
        }
    }

    static func makeItems(page: Int, pageSize: Int, totalItems: Int) -> [FeedItem] {
        let start = (page - 1) * pageSize
        guard start < totalItems else { return [] }
        let end = min(start + pageSize, totalItems)
        return (start..<end).map { index in
            let number = index + 1
            return FeedItem(
                id: "item-\(number)",
                title: "Mục #\(number)",
                subtitle: "Trang \(page) · mock feed item"
            )
        }
    }
}
