import Foundation

enum NotchToastKind: Equatable, Sendable {
    case resolving
    case success
    case duplicate
    case error
    case batch(count: Int)

    /// Success without a track (plugin notification, backup, routed drop) carries no music styling.
    func isPlain(track: TrackRecord?) -> Bool { self == .success && track == nil }
}
