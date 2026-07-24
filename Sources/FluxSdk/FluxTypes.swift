import Foundation

public protocol FluxState: Equatable {}
public protocol FluxAction {}

/// Event contain Input and Output
public protocol FluxEvent {
    associatedtype Input
    associatedtype Output

    var asInput: Input? { get }
    var asOutput: Output? { get }
}

/// - Init Protocol
public protocol FluxConstructible {
    init()
}
