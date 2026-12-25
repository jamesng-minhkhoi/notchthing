import CryptoKit
import Foundation

public enum PluginInstallError: Error, LocalizedError {
    case invalidDownloadURL
    case invalidPluginId
    case downloadFailed(Int)
    case downloadTooLarge
    case missingChecksum
    case checksumMismatch(expected: String, actual: String)
    case extractionFailed
    case unsafeArchive
    case missingManifestAfterExtract
    case manifestMismatch
    case notAllowedHere

    public var errorDescription: String? {
        switch self {
        case .invalidDownloadURL: return "Registry entry does not provide a valid HTTPS downloadUrl."
        case .invalidPluginId: return "Plugin ID contains invalid or unsafe path characters."
        case .downloadFailed(let code): return "Plugin download failed (HTTP \(code))."
        case .downloadTooLarge: return "Plugin archive exceeds the 15 MB download limit."
        case .missingChecksum: return "Registry entry is missing a valid 64-character SHA-256 checksum."
        case .checksumMismatch(let expected, let actual):
            return "SHA-256 verification failed (expected \(expected.prefix(12))…, got \(actual.prefix(12))…)."
        case .extractionFailed: return "Failed to unpack plugin archive."
        case .unsafeArchive: return "Plugin archive failed symlink, file count, or unpacked size safety checks."
        case .missingManifestAfterExtract: return "Plugin archive does not contain manifest.json."
        case .manifestMismatch: return "Extracted manifest.json does not match registry entry ID or permissions."
        case .notAllowedHere: return "This edition runs only the plugins it comes with."
        }
    }
}

/// Single-Responsibility service for downloading, SHA-256 verifying, and unpacking community plugins.
public enum PluginInstallerService {
    nonisolated static let maxDownloadBytes = 15 * 1024 * 1024
    nonisolated static let maxUnpackedBytes: Int64 = 35 * 1024 * 1024
    nonisolated static let maxUnpackedFiles = 250

    public nonisolated static func sha256Hex(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    public static func isNewerVersion(_ remote: String, than local: String) -> Bool {
        let rParts = remote.split(separator: ".").compactMap { Int($0) }
        let lParts = local.split(separator: ".").compactMap { Int($0) }
        let count = max(rParts.count, lParts.count)
        for idx in 0..<count {
            let rv = idx < rParts.count ? rParts[idx] : 0
            let lv = idx < lParts.count ? lParts[idx] : 0
            if rv != lv { return rv > lv }
        }
        return false
    }

    public nonisolated static func verifySHA256(data: Data, expectedHex: String?) throws {
        guard let expected = expectedHex?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !expected.isEmpty,
              expected.count == 64 else {
            throw PluginInstallError.missingChecksum
        }
        let actual = sha256Hex(of: data)
        if actual != expected {
            throw PluginInstallError.checksumMismatch(expected: expected, actual: actual)
        }
    }

    nonisolated static func isValidPluginId(_ pluginId: String) -> Bool {
        guard !pluginId.isEmpty,
              pluginId != ".",
              !pluginId.contains(".."),
              !pluginId.contains("/"),
              !pluginId.contains("\\") else {
            return false
        }
        return pluginId.range(of: "^[a-zA-Z0-9][a-zA-Z0-9._-]{0,127}$", options: .regularExpression) != nil
    }

    nonisolated static func isContainedDestination(_ destDir: URL, inside parentDir: URL) -> Bool {
        let parentPath = parentDir.standardizedFileURL.path
        let prefix = parentPath.hasSuffix("/") ? parentPath : parentPath + "/"
        return destDir.standardizedFileURL.path.hasPrefix(prefix)
    }

    nonisolated static func validateDirectoryContents(at root: URL) throws {
        if (try? root.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true {
            throw PluginInstallError.unsafeArchive
        }
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: root,
            includingPropertiesForKeys: [.isSymbolicLinkKey, .isRegularFileKey, .fileSizeKey],
            options: []
        ) else {
            throw PluginInstallError.unsafeArchive
        }
        var fileCount = 0
        var totalSize: Int64 = 0
        while let item = enumerator.nextObject() as? URL {
            let values = try item.resourceValues(forKeys: [.isSymbolicLinkKey, .isRegularFileKey, .fileSizeKey])
            if values.isSymbolicLink == true {
                throw PluginInstallError.unsafeArchive
            }
            if values.isRegularFile == true {
                fileCount += 1
                totalSize += Int64(values.fileSize ?? 0)
                if fileCount > maxUnpackedFiles || totalSize > maxUnpackedBytes {
                    throw PluginInstallError.unsafeArchive
                }
            }
        }
    }

    nonisolated static func unpackAndValidateZip(_ data: Data, zipURL: URL, unpackDir: URL) throws -> URL {
        guard data.count <= maxDownloadBytes else {
            throw PluginInstallError.downloadTooLarge
        }
        try data.write(to: zipURL, options: .atomic)
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        proc.arguments = ["-xk", zipURL.path, unpackDir.path]
        try proc.run()
        proc.waitUntilExit()
        guard proc.terminationStatus == 0 else {
            throw PluginInstallError.extractionFailed
        }
        try validateDirectoryContents(at: unpackDir)
        guard let validSource = locateManifestDirectory(in: unpackDir) else {
            throw PluginInstallError.missingManifestAfterExtract
        }
        return validSource
    }

    nonisolated static func installValidatedDirectory(
        _ sourceDir: URL,
        pluginId: String,
        into pluginsDirectory: URL
    ) throws -> URL {
        guard isValidPluginId(pluginId) else {
            throw PluginInstallError.invalidPluginId
        }
        let destDir = pluginsDirectory.appendingPathComponent(pluginId)
        guard isContainedDestination(destDir, inside: pluginsDirectory) else {
            throw PluginInstallError.invalidPluginId
        }
        let fm = FileManager.default
        try fm.createDirectory(at: pluginsDirectory, withIntermediateDirectories: true)
        if fm.fileExists(atPath: destDir.path) {
            try fm.removeItem(at: destDir)
        }
        try fm.copyItem(at: sourceDir, to: destDir)
        return destDir
    }

    public static func downloadAndInstall(entry: RegistryEntry, into pluginsDirectory: URL) async throws -> URL {
        guard isValidPluginId(entry.id) else {
            throw PluginInstallError.invalidPluginId
        }
        guard let rawURL = entry.downloadUrl,
              let url = URL(string: rawURL),
              url.scheme == "https" else {
            throw PluginInstallError.invalidDownloadURL
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(status) else {
            throw PluginInstallError.downloadFailed(status)
        }
        if response.expectedContentLength > Int64(maxDownloadBytes) || data.count > maxDownloadBytes {
            throw PluginInstallError.downloadTooLarge
        }

        let prepared = try await Task.detached(priority: .userInitiated) { () -> (stagingDir: URL, validSource: URL, manifestData: Data) in
            try verifySHA256(data: data, expectedHex: entry.sha256)

            let fm = FileManager.default
            let stagingDir = fm.temporaryDirectory.appendingPathComponent("nt-install-\(UUID().uuidString)")
            let zipURL = stagingDir.appendingPathComponent("bundle.zip")
            let unpackDir = stagingDir.appendingPathComponent("unpacked")
            try fm.createDirectory(at: unpackDir, withIntermediateDirectories: true)
            do {
                let validSource = try unpackAndValidateZip(data, zipURL: zipURL, unpackDir: unpackDir)
                let manifestURL = validSource.appendingPathComponent("manifest.json")
                guard let manifestData = try? Data(contentsOf: manifestURL) else {
                    throw PluginInstallError.missingManifestAfterExtract
                }
                return (stagingDir, validSource, manifestData)
            } catch {
                try? fm.removeItem(at: stagingDir)
                throw error
            }
        }.value

        do {
            guard let manifest = try? JSONDecoder().decode(PluginManifest.self, from: prepared.manifestData) else {
                throw PluginInstallError.missingManifestAfterExtract
            }
            guard isValidPluginId(manifest.id),
                  manifest.id == entry.id,
                  Set(manifest.permissions).isSubset(of: Set(entry.permissions)) else {
                throw PluginInstallError.manifestMismatch
            }
            return try await Task.detached(priority: .userInitiated) {
                defer { try? FileManager.default.removeItem(at: prepared.stagingDir) }
                return try installValidatedDirectory(prepared.validSource, pluginId: entry.id, into: pluginsDirectory)
            }.value
        } catch {
            try? FileManager.default.removeItem(at: prepared.stagingDir)
            throw error
        }
    }

    nonisolated static func locateManifestDirectory(in root: URL) -> URL? {
        let fm = FileManager.default
        if fm.fileExists(atPath: root.appendingPathComponent("manifest.json").path) {
            return root
        }
        guard let children = try? fm.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }
        return children.first(where: { fm.fileExists(atPath: $0.appendingPathComponent("manifest.json").path) })
    }
}
