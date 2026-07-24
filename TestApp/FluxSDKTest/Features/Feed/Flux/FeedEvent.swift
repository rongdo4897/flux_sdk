import Foundation
import FluxSdk

enum FeedEvent: FluxEvent {
    case input(Input)
    case output(Output)

    enum Input {
        case appear
        case pullToRefresh
        case loadMore
        case retry
        case tapItem(String)
        case clearSelection
        case changeScenario(FeedDemoScenario)
        case dismissToast
    }

    enum Output {
        case render(FeedState)
        case showToast(String)
        case openDetail(FeedItem)
    }

    var asInput: Input? {
        if case let .input(value) = self { return value }
        return nil
    }

    var asOutput: Output? {
        if case let .output(value) = self { return value }
        return nil
    }
}
