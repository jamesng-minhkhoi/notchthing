import CryptoKit
import Foundation

public enum PluginSourceInputKind: Equatable, Sendable {
    case registryFeed(URL)
    case zipBundle(URL)
    case githubRepo(owner: String, repo: String)

    public static func classify(_ rawInput: String) -> PluginSourceInputKind? {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(), scheme == "https" {
            if url.host?.lowercased() == "github.com" {
                return classifyGitHubURL(url)
            }
            let lowerPath = url.path.lowercased()
            if lowerPath.hasSuffix("registry.json") {
                return .registryFeed(url)
            }
            if lowerPath.hasSuffix(".zip") {
                return .zipBundle(url)
            }
            return nil
        }

        let clean = trimmed.replacingOccurrences(of: ".git", with: "")
        let parts = clean.split(separator: "/").map(String.init)
        if parts.count == 2,
           !parts[0].isEmpty,
           !parts[1].isEmpty,
           !parts[0].contains("."),
           !trimmed.contains("://") {
            if parts[1].lowercased().contains("registry"),
               let raw = URL(string: "https://raw.githubusercontent.com/\(parts[0])/\(parts[1])/main/registry.json") {
                return .registryFeed(raw)
            }
            return .githubRepo(owner: parts[0], repo: parts[1])
        }
        return nil
    }

    private static func classifyGitHubURL(_ url: URL) -> PluginSourceInputKind? {
        let parts = url.path.split(separator: "/").map(String.init)
        if parts.count >= 4, parts[2] == "blob", parts.last?.lowercased() == "registry.json" {
            let tail = parts.dropFirst(4).joined(separator: "/")
            if let raw = URL(string: "https://raw.githubusercontent.com/\(parts[0])/\(parts[1])/\(parts[3])/\(tail)") {
                return .registryFeed(raw)
            }
        }
        guard parts.count >= 2 else { return nil }
        let repoName = parts[1].replacingOccurrences(of: ".git", with: "")
        if repoName.lowercased().contains("registry"),
           let raw = URL(string: "https://raw.githubusercontent.com/\(parts[0])/\(repoName)/main/registry.json") {
            return .registryFeed(raw)
        }
        return .githubRepo(owner: parts[0], repo: repoName)
    }
}

public enum NotchDeepLinkRoute: Equatable, Sendable {
    /// Opens a loaded plugin's options. Raised inside the app only, never parsed from a link.
    case options(pluginId: String)
    case installId(String)
    case installRepo(String)
    case installZip(URL, sha256: String?)
    case installFromRegistry(url: URL, pluginId: String?)
    case addRegistry(URL)

    public static func parse(_ url: URL) -> NotchDeepLinkRoute? {
        guard url.scheme?.lowercased() == "notchthing",
              let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let items = comps.queryItems ?? []
        func q(_ name: String) -> String? {
            items.first(where: { $0.name == name })?.value?.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        switch url.host?.lowercased() {
        case "install":
            if let regRaw = q("registry"), let regURL = URL(string: regRaw), regURL.scheme?.lowercased() == "https" {
                return .installFromRegistry(url: regURL, pluginId: q("id"))
            }
            if let repo = q("repo"), !repo.isEmpty {
                return .installRepo(repo)
            }
            if let zipRaw = q("url") ?? q("zip"),
               let zipURL = URL(string: zipRaw),
               zipURL.scheme?.lowercased() == "https" {
                return .installZip(zipURL, sha256: q("sha256"))
            }
            let idPath = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            return idPath.isEmpty ? nil : .installId(idPath)

        case "registry":
            let action = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
            let isAdd = action == "add" || action.isEmpty
            if isAdd, let raw = q("url") ?? q("registry"), let regURL = URL(string: raw), regURL.scheme?.lowercased() == "https" {
                return .addRegistry(regURL)
            }
            return nil

        default:
            return nil
        }
    }
}

public struct StagedPluginInstall: Identifiable, Sendable {
    public var id: String { entry.id }
    public let entry: RegistryEntry
    public let stagingDir: URL
    public let sourceCode: String
    public let sha256: String
    public let originLabel: String
    public let isDirectSource: Bool
}

public enum CommunityImportError: Error, LocalizedError {
    case unrecognizedInput
    case invalidManifest
    case missingPluginScript
    case releaseDownloadNotFound(String)
    case unsafeArchiveOrPath

    public var errorDescription: String? {
        switch self {
        case .unrecognizedInput:
            return "Enter a GitHub repo (owner/repo), HTTPS .zip URL, or registry.json URL."
        case .invalidManifest:
            return "Plugin is missing a valid manifest.json."
        case .missingPluginScript:
            return "Plugin archive is missing plugin.js."
        case .releaseDownloadNotFound(let repo):
            return "Could not find a .zip release or manifest.json in \(repo)."
        case .unsafeArchiveOrPath:
            return "Archive extraction failed or did not contain a valid plugin folder."
        }
    }
}

/// Downloads/stages direct GitHub repos, HTTPS .zip archives, or local folders before user consent.
public enum CommunityPluginImportService {
    private struct StageOrigin: Sendable {
        let label: String
        let downloadUrl: String?
        let repoOverride: String?
        let isDirect: Bool
    }

    private struct GitHubReleaseAsset: Decodable {
        let name: String
        let browser_download_url: String
    }

    private struct GitHubReleasePayload: Decodable {
        let tag_name: String?
        let assets: [GitHubReleaseAsset]
    }

    public static func prepareDirectInstall(input: String, expectedSHA256: String? = nil) async throws -> StagedPluginInstall {
        guard let kind = PluginSourceInputKind.classify(input) else {
            throw CommunityImportError.unrecognizedInput
        }
        switch kind {
        case .zipBundle(let url):
            let origin = StageOrigin(label: url.host ?? "Direct .zip", downloadUrl: url.absoluteString, repoOverride: nil, isDirect: true)
            return try await stageZipURL(url, origin: origin, expectedSHA256: expectedSHA256)
        case .githubRepo(let owner, let repo):
            return try await stageGitHubRepo(owner: owner, repo: repo, expectedSHA256: expectedSHA256)
        case .registryFeed:
            throw CommunityImportError.unrecognizedInput
        }
    }

    public static func prepareLocalInstall(url: URL) throws -> StagedPluginInstall {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else {
            throw CommunityImportError.unsafeArchiveOrPath
        }

        if !isDir.boolValue && url.pathExtension.lowercased() == "zip" {
            if let fileSize = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
               fileSize > PluginInstallerService.maxDownloadBytes {
                throw PluginInstallError.downloadTooLarge
            }
            let data = try Data(contentsOf: url)
            let origin = StageOrigin(label: url.lastPathComponent, downloadUrl: nil, repoOverride: nil, isDirect: true)
            return try unpackZipData(data, origin: origin)
        }
        guard isDir.boolValue, let sourceRoot = PluginInstallerService.locateManifestDirectory(in: url) else {
            throw CommunityImportError.invalidManifest
        }
        do {
            try PluginInstallerService.validateDirectoryContents(at: sourceRoot)
        } catch {
            throw CommunityImportError.unsafeArchiveOrPath
        }
        let stageRoot = fm.temporaryDirectory.appendingPathComponent("nt-stage-\(UUID().uuidString)")
        try fm.createDirectory(at: stageRoot, withIntermediateDirectories: true)
        let dest = stageRoot.appendingPathComponent("plugin")
        do {
            try fm.copyItem(at: sourceRoot, to: dest)
            let origin = StageOrigin(label: "Local folder", downloadUrl: nil, repoOverride: nil, isDirect: true)
            return try buildStagedResult(pluginDir: dest, sha256: "local-folder", origin: origin)
        } catch {
            try? fm.removeItem(at: stageRoot)
            throw error
        }
    }

    @discardableResult
    public static func commitStagedInstall(_ staged: StagedPluginInstall, into pluginsDirectory: URL) throws -> URL {
        defer { cleanupStaging(staged) }
        guard PluginInstallerService.isValidPluginId(staged.entry.id) else {
            throw CommunityImportError.unsafeArchiveOrPath
        }
        do {
            try PluginInstallerService.validateDirectoryContents(at: staged.stagingDir)
            return try PluginInstallerService.installValidatedDirectory(
                staged.stagingDir,
                pluginId: staged.entry.id,
                into: pluginsDirectory
            )
        } catch PluginInstallError.invalidPluginId, PluginInstallError.unsafeArchive {
            throw CommunityImportError.unsafeArchiveOrPath
        }
    }

    public static func cleanupStaging(_ staged: StagedPluginInstall) {
        let fm = FileManager.default
        let tempPath = fm.temporaryDirectory.standardizedFileURL.path
        let prefix = tempPath.hasSuffix("/") ? tempPath : tempPath + "/"
        var candidate = staged.stagingDir.standardizedFileURL
        for _ in 0..<5 {
            if candidate.lastPathComponent.hasPrefix("nt-stage-") && candidate.path.hasPrefix(prefix) {
                try? fm.removeItem(at: candidate)
                return
            }
            let parent = candidate.deletingLastPathComponent().standardizedFileURL
            if parent.path == candidate.path { break }
            candidate = parent
        }
    }

    private static func stageGitHubRepo(owner: String, repo: String, expectedSHA256: String?) async throws -> StagedPluginInstall {
        let slug = "\(owner)/\(repo)"
        if let apiURL = URL(string: "https://api.github.com/repos/\(owner)/\(repo)/releases/latest") {
            var req = URLRequest(url: apiURL)
            req.timeoutInterval = 6
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            if let (data, resp) = try? await URLSession.shared.data(for: req),
               let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
               let rel = try? JSONDecoder().decode(GitHubReleasePayload.self, from: data),
               let asset = rel.assets.first(where: { $0.name.lowercased().hasSuffix(".zip") }),
               let assetURL = URL(string: asset.browser_download_url),
               assetURL.scheme?.lowercased() == "https" {
                let origin = StageOrigin(label: slug, downloadUrl: assetURL.absoluteString, repoOverride: slug, isDirect: true)
                return try await stageZipURL(assetURL, origin: origin, expectedSHA256: expectedSHA256)
            }
        }

        // Fallback for repos without tagged .zip releases: pull raw manifest.json + plugin.js
        for branch in ["main", "master"] {
            guard let mURL = URL(string: "https://raw.githubusercontent.com/\(owner)/\(repo)/\(branch)/manifest.json"),
                  let sURL = URL(string: "https://raw.githubusercontent.com/\(owner)/\(repo)/\(branch)/plugin.js") else {
                continue
            }
            let (mData, mResp) = try await URLSession.shared.data(from: mURL)
            guard (mResp as? HTTPURLResponse)?.statusCode == 200 else { continue }
            let (sData, sResp) = try await URLSession.shared.data(from: sURL)
            guard (sResp as? HTTPURLResponse)?.statusCode == 200 else { continue }
            guard mData.count + sData.count <= PluginInstallerService.maxDownloadBytes else {
                throw PluginInstallError.downloadTooLarge
            }

            let origin = StageOrigin(label: slug, downloadUrl: nil, repoOverride: slug, isDirect: true)
            let stagedRaw = try await Task.detached(priority: .userInitiated) { () -> (stageRoot: URL, stageDir: URL, digest: String) in
                let fm = FileManager.default
                let stageRoot = fm.temporaryDirectory.appendingPathComponent("nt-stage-\(UUID().uuidString)")
                let stageDir = stageRoot.appendingPathComponent("plugin")
                try fm.createDirectory(at: stageDir, withIntermediateDirectories: true)
                do {
                    try mData.write(to: stageDir.appendingPathComponent("manifest.json"), options: .atomic)
                    try sData.write(to: stageDir.appendingPathComponent("plugin.js"), options: .atomic)
                    let digest = PluginInstallerService.sha256Hex(of: mData + sData)
                    return (stageRoot, stageDir, digest)
                } catch {
                    try? fm.removeItem(at: stageRoot)
                    throw error
                }
            }.value
            do {
                return try buildStagedResult(pluginDir: stagedRaw.stageDir, sha256: stagedRaw.digest, origin: origin)
            } catch {
                try? FileManager.default.removeItem(at: stagedRaw.stageRoot)
                throw error
            }
        }

        throw CommunityImportError.releaseDownloadNotFound(slug)
    }

    private static func stageZipURL(_ url: URL, origin: StageOrigin, expectedSHA256: String?) async throws -> StagedPluginInstall {
        let (data, resp) = try await URLSession.shared.data(from: url)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(code) else {
            throw PluginInstallError.downloadFailed(code)
        }
        if resp.expectedContentLength > Int64(PluginInstallerService.maxDownloadBytes)
            || data.count > PluginInstallerService.maxDownloadBytes {
            throw PluginInstallError.downloadTooLarge
        }
        let unpacked = try await Task.detached(priority: .userInitiated) { () -> (stageRoot: URL, validSource: URL, digest: String) in
            if let expected = expectedSHA256?.trimmingCharacters(in: .whitespacesAndNewlines), !expected.isEmpty {
                try PluginInstallerService.verifySHA256(data: data, expectedHex: expected)
            }
            return try unpackZipToDisk(data)
        }.value
        do {
            return try buildStagedResult(pluginDir: unpacked.validSource, sha256: unpacked.digest, origin: origin)
        } catch {
            try? FileManager.default.removeItem(at: unpacked.stageRoot)
            throw error
        }
    }

    private static func unpackZipData(_ data: Data, origin: StageOrigin) throws -> StagedPluginInstall {
        let unpacked = try unpackZipToDisk(data)
        do {
            return try buildStagedResult(pluginDir: unpacked.validSource, sha256: unpacked.digest, origin: origin)
        } catch {
            try? FileManager.default.removeItem(at: unpacked.stageRoot)
            throw error
        }
    }

    private nonisolated static func unpackZipToDisk(_ data: Data) throws -> (stageRoot: URL, validSource: URL, digest: String) {
        guard data.count <= PluginInstallerService.maxDownloadBytes else {
            throw PluginInstallError.downloadTooLarge
        }
        let fm = FileManager.default
        let stageRoot = fm.temporaryDirectory.appendingPathComponent("nt-stage-\(UUID().uuidString)")
        let zipURL = stageRoot.appendingPathComponent("bundle.zip")
        let unpackDir = stageRoot.appendingPathComponent("unpacked")
        try fm.createDirectory(at: unpackDir, withIntermediateDirectories: true)
        do {
            let validSource = try PluginInstallerService.unpackAndValidateZip(data, zipURL: zipURL, unpackDir: unpackDir)
            let digest = PluginInstallerService.sha256Hex(of: data)
            return (stageRoot, validSource, digest)
        } catch {
            try? fm.removeItem(at: stageRoot)
            if case PluginInstallError.downloadTooLarge = error { throw error }
            if error is CommunityImportError { throw error }
            throw CommunityImportError.unsafeArchiveOrPath
        }
    }

    private static func buildStagedResult(pluginDir: URL, sha256: String, origin: StageOrigin) throws -> StagedPluginInstall {
        let manifestURL = pluginDir.appendingPathComponent("manifest.json")
        let scriptURL = pluginDir.appendingPathComponent("plugin.js")
        guard let manifestData = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(PluginManifest.self, from: manifestData) else {
            throw CommunityImportError.invalidManifest
        }
        guard PluginInstallerService.isValidPluginId(manifest.id) else {
            throw CommunityImportError.unsafeArchiveOrPath
        }
        guard let scriptText = try? String(contentsOf: scriptURL, encoding: .utf8), !scriptText.isEmpty else {
            throw CommunityImportError.missingPluginScript
        }
        let repo = origin.repoOverride ?? (manifest.repository.isEmpty ? origin.label : manifest.repository)
        let entry = RegistryEntry(
            id: manifest.id,
            name: manifest.name,
            shortName: manifest.shortName,
            author: manifest.author.isEmpty ? origin.label : manifest.author,
            official: false,
            builtIn: false,
            description: manifest.description.isEmpty ? "Community NotchThing plugin" : manifest.description,
            repo: repo,
            path: nil,
            latestVersion: manifest.version,
            minHostVersion: manifest.minHostVersion.isEmpty ? "2.0.0" : manifest.minHostVersion,
            permissions: manifest.permissions,
            dropTypes: manifest.dropTypes,
            downloadUrl: origin.downloadUrl,
            sha256: sha256,
            originLabel: origin.label
        )
        return StagedPluginInstall(
            entry: entry,
            stagingDir: pluginDir,
            sourceCode: scriptText,
            sha256: sha256,
            originLabel: origin.label,
            isDirectSource: origin.isDirect
        )
    }
}
