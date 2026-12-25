import Foundation

public enum UpdateCheckStatus: Equatable {
    case idle
    case checking
    case upToDate
    case available(
        version: String,
        notes: [String],
        sizeLabel: String?,
        canSparkleInstall: Bool,
        releaseURL: URL?
    )
    case error(String)
}
