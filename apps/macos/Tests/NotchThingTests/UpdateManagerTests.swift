#if !APPSTORE
import Foundation
import Testing
@testable import NotchThing

@Suite("UpdateManagerAppcastEvaluation")
struct UpdateManagerTests {
    private static let sampleXML = """
    <?xml version="1.0" encoding="utf-8"?>
    <rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
      <channel>
        <item>
          <title>NotchThing 2.4.5</title>
          <sparkle:version>2.4.5</sparkle:version>
          <sparkle:shortVersionString>2.4.5</sparkle:shortVersionString>
          <sparkle:minimumSystemVersion>14.2</sparkle:minimumSystemVersion>
          <description><![CDATA[<ul><li>Sequoia Silk motion</li><li>Zero-gatekeeping plugins</li></ul>]]></description>
          <enclosure url="https://example.com/NotchThing-2.4.5-arm64.zip" length="3449512" type="application/octet-stream" />
        </item>
        <item>
          <title>NotchThing 2.4.4</title>
          <sparkle:version>2.4.4</sparkle:version>
          <sparkle:shortVersionString>2.4.4</sparkle:shortVersionString>
          <sparkle:minimumSystemVersion>14.2</sparkle:minimumSystemVersion>
          <description><![CDATA[<ul><li>Kinetic Quick Notes</li></ul>]]></description>
          <enclosure url="https://example.com/NotchThing-2.4.4-arm64.zip" length="3319612" type="application/octet-stream" />
        </item>
      </channel>
    </rss>
    """

    private let supportedOS = OperatingSystemVersion(majorVersion: 15, minorVersion: 2, patchVersion: 0)

    @Test("Allows Sparkle 1-click install when CFBundleVersion matches semver order")
    func matchingBundleVersionEnablesSparkleInstall() {
        let status = AppcastEvaluator.evaluate(
            Self.sampleXML,
            currentShortVersion: "2.4.4",
            currentBundleVersion: "2.4.4",
            isBundledApp: true,
            osVersion: supportedOS
        )
        guard case .available(let version, let notes, let size, let canSparkle, _) = status else {
            Issue.record("Expected available update, got \(status)")
            return
        }
        #expect(version == "2.4.5")
        #expect(notes == ["Sequoia Silk motion", "Zero-gatekeeping plugins"])
        #expect(size == "3.3 MB")
        #expect(canSparkle == true)
    }

    @Test("Falls back to Release Page when legacy integer CFBundleVersion breaks Sparkle order")
    func legacyIntegerBuildNumberDisablesSparkleInstall() {
        let status = AppcastEvaluator.evaluate(
            Self.sampleXML,
            currentShortVersion: "2.4.4",
            currentBundleVersion: "244",
            isBundledApp: true,
            osVersion: supportedOS
        )
        guard case .available(let version, _, _, let canSparkle, let releaseURL) = status else {
            Issue.record("Expected available update, got \(status)")
            return
        }
        #expect(version == "2.4.5")
        #expect(canSparkle == false)
        #expect(releaseURL?.absoluteString == "https://github.com/jamesng-minhkhoi/notchthing/releases/tag/v2.4.5")
    }

    @Test("Reports up-to-date when installed version matches latest appcast item")
    func upToDateWhenMatchingLatest() {
        let status = AppcastEvaluator.evaluate(
            Self.sampleXML,
            currentShortVersion: "2.4.5",
            currentBundleVersion: "2.4.5",
            isBundledApp: true,
            osVersion: supportedOS
        )
        #expect(status == .upToDate)
    }

    @Test("Disables Sparkle install when unbundled and filters incompatible macOS versions")
    func unbundledAndMinimumOSFiltering() {
        let unbundled = AppcastEvaluator.evaluate(
            Self.sampleXML,
            currentShortVersion: "2.4.4",
            currentBundleVersion: "2.4.4",
            isBundledApp: false,
            osVersion: supportedOS
        )
        if case .available(_, _, _, let canSparkle, _) = unbundled {
            #expect(canSparkle == false)
        } else {
            Issue.record("Expected available update when unbundled")
        }

        let oldOS = OperatingSystemVersion(majorVersion: 13, minorVersion: 6, patchVersion: 0)
        let incompatible = AppcastEvaluator.evaluate(
            Self.sampleXML,
            currentShortVersion: "2.4.0",
            currentBundleVersion: "2.4.0",
            isBundledApp: true,
            osVersion: oldOS
        )
        #expect(incompatible == .upToDate)
    }
}
#endif
