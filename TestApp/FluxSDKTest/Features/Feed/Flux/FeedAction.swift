import Foundation
import FluxSdk

enum FeedAction: FluxAction {
    case setScenario(FeedDemoScenario)
    case setPhase(FeedLoadPhase)
    case setLastAction(String)
    case setStatus(String)
    case loadSucceeded(items: [FeedItem], page: Int, hasMore: Bool, replace: Bool)
    case loadFailed(String)
    case clearError
    case selectItem(FeedItem?)
    case showToast(String?)
}
