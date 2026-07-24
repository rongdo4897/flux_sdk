import Foundation
import FluxSdk

typealias FeedViewModel = FluxViewModel<
    FeedState,
    FeedAction,
    FeedEvent,
    FeedStore,
    FeedReducer,
    FeedActionCreator
>
