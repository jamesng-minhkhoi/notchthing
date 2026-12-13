import Foundation
import Testing
@testable import NotchThing

@Suite("CommunityInstallAndDeepLinks")
struct CommunityInstallTests {
    @Test("Classifies owner/repo, GitHub URLs, zip URLs, and registry feeds")
    func classifiesSourceInputs() {
        #expect(
            PluginSourceInputKind.classify("acme-dev/linear-notch")
                == .githubRepo(owner: "acme-dev", repo: "linear-notch")
        )
        #expect(
            PluginSourceInputKind.classify("https://github.com/acme-dev/linear-notch.git")
                == .githubRepo(owner: "acme-dev", repo: "linear-notch")
        )
        #expect(
            PluginSourceInputKind.classify("https://cdn.example.com/linear-v1.0.0.zip")
                == .zipBundle(URL(string: "https://cdn.example.com/linear-v1.0.0.zip")!)
        )
        #expect(
            PluginSourceInputKind.classify("https://plugins.example.com/registry.json")
                == .registryFeed(URL(string: "https://plugins.example.com/registry.json")!)
        )
        #expect(PluginSourceInputKind.classify("http://insecure.example.com/plugin.zip") == nil)
        #expect(PluginSourceInputKind.classify("http://insecure.example.com/registry.json") == nil)
    }

    @Test("Parses notchthing:// community install and registry deep links")
    func parsesDeepLinks() {
        #expect(
            NotchDeepLinkRoute.parse(URL(string: "notchthing://install/com.notchthing.focus-timer")!)
                == .installId("com.notchthing.focus-timer")
        )
        #expect(
            NotchDeepLinkRoute.parse(URL(string: "notchthing://install?repo=acme-dev/linear-notch")!)
                == .installRepo("acme-dev/linear-notch")
        )
        #expect(
            NotchDeepLinkRoute.parse(URL(string: "notchthing://install?url=https://cdn.example.com/p.zip&sha256=abc")!)
                == .installZip(URL(string: "https://cdn.example.com/p.zip")!, sha256: "abc")
        )
        #expect(
            NotchDeepLinkRoute.parse(
                URL(string: "notchthing://install?registry=https://acme.dev/registry.json&id=dev.acme.linear")!
            ) == .installFromRegistry(url: URL(string: "https://acme.dev/registry.json")!, pluginId: "dev.acme.linear")
        )
        #expect(
            NotchDeepLinkRoute.parse(URL(string: "notchthing://registry/add?url=https://acme.dev/registry.json")!)
                == .addRegistry(URL(string: "https://acme.dev/registry.json")!)
        )
        #expect(
            NotchDeepLinkRoute.parse(URL(string: "notchthing://registry/add?url=http://acme.dev/registry.json")!)
                == nil
        )
    }

    @Test("Stages local community folder, extracts source, and commits to Plugins directory")
    func stagesAndCommitsLocalPlugin() throws {
        let fm = FileManager.default
        let tempRoot = fm.temporaryDirectory.appendingPathComponent("nt-community-test-\(UUID().uuidString)")
        let srcDir = tempRoot.appendingPathComponent("src")
        let pluginsDir = tempRoot.appendingPathComponent("plugins")
        try fm.createDirectory(at: srcDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tempRoot) }

        let manifestJSON = """
        {
          "id": "dev.acme.sample",
          "name": "Acme Sample",
          "shortName": "Sample",
          "icon": "puzzlepiece",
          "version": "1.2.0",
          "minHostVersion": "2.0.0",
          "author": "Acme",
          "repository": "acme-dev/sample-notch",
          "description": "Sample community widget",
          "entry": "plugin.js",
          "permissions": ["network"]
        }
        """
        let pluginJS = "notch.render(function () { return ui.text('ok'); });\n"
        try manifestJSON.write(to: srcDir.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
        try pluginJS.write(to: srcDir.appendingPathComponent("plugin.js"), atomically: true, encoding: .utf8)

        let staged = try CommunityPluginImportService.prepareLocalInstall(url: srcDir)
        #expect(staged.entry.id == "dev.acme.sample")
        #expect(staged.entry.permissions == [.network])
        #expect(staged.sourceCode.contains("ui.text('ok')"))
        #expect(staged.isDirectSource)

        let destDir = try CommunityPluginImportService.commitStagedInstall(staged, into: pluginsDir)
        #expect(fm.fileExists(atPath: destDir.appendingPathComponent("plugin.js").path))

        let localEntries = BuiltInPluginCatalog.locallyInstalledEntries(in: pluginsDir)
        #expect(localEntries.count == 1)
        #expect(localEntries.first?.id == "dev.acme.sample")
        #expect(localEntries.first?.originLabel == "acme-dev/sample-notch")
    }

    @Test("Classifies GitHub registry repo URLs and blob registry.json links as registry feeds")
    func classifiesGitHubRegistryURLs() throws {
        let expected1 = try #require(
            URL(string: "https://raw.githubusercontent.com/jamesng-minhkhoi/notchthing-registry/main/registry.json")
        )
        let expected2 = try #require(
            URL(string: "https://raw.githubusercontent.com/acme/plugins/main/registry.json")
        )
        #expect(PluginSourceInputKind.classify("https://github.com/jamesng-minhkhoi/notchthing-registry") == .registryFeed(expected1))
        #expect(PluginSourceInputKind.classify("https://github.com/acme/plugins/blob/main/registry.json") == .registryFeed(expected2))
    }
}
