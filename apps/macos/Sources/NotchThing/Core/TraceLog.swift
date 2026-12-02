import Foundation
import OSLog

enum TraceLog {
    private static let logger = Logger(subsystem: "com.notchthing.app", category: "trace")

    static func write(_ category: String, _ message: String) {
        logger.debug("[\(category, privacy: .public)] \(message, privacy: .public)")
    }
}
