import Foundation

public protocol ReachabilityService: Sendable {
    var isOnline: Bool { get async }
}
