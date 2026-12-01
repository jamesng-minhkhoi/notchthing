import CryptoKit
import Foundation

public enum PluginInstallError: Error, LocalizedError {
    case invalidDownloadURL
    case downloadFailed(Int)
    case missingChecksum
    case checksumMismatch(expected: String, actual: String)
    case extractionFailed
    case missingManifestAfterExtract

    public var errorDescription: String? {
        switch self {
        case .invalidDownloadURL: return "Registry entry does not provide a valid HTTPS downloadUrl."
        case .downloadFailed(let code): return "Plugin download failed (HTTP \(code))."
        case .missingChecksum: return "Registry entry is missing a valid 64-character SHA-256 checksum."
        case .checksumMismatch(let expected, let actual):
            return "SHA-256 verification failed (expected \(expected.prefix(12))…, got \(actual.prefix(12))…)."
        case .extractionFailed: return "Failed to unpack plugin archive."
        case .missingManifestAfterExtract: return "Plugin archive does not contain manifest.json."
        }
    }
}

/// Single-Responsibility service for downloading, SHA-256 verifying, and unpacking community plugins.
public enum PluginInstallerService {
    public static func sha256Hex(of data: Data) -> String {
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

    public static func verifySHA256(data: Data, expectedHex: String?) throws {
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

    public static func downloadAndInstall(entry: RegistryEntry, into pluginsDirectory: URL) async throws -> URL {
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
        try verifySHA256(data: data, expectedHex: entry.sha256)

        let fm = FileManager.default
        let stagingDir = fm.temporaryDirectory.appendingPathComponent("nt-install-\(UUID().uuidString)")
        let zipURL = stagingDir.appendingPathComponent("bundle.zip")
        let unpackDir = stagingDir.appendingPathComponent("unpacked")
        try fm.createDirectory(at: unpackDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stagingDir) }

        try data.write(to: zipURL, options: .atomic)
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        proc.arguments = ["-xk", zipURL.path, unpackDir.path]
        try proc.run()
        proc.waitUntilExit()
        guard proc.terminationStatus == 0 else {
            throw PluginInstallError.extractionFailed
        }

        let sourceDir = locateManifestDirectory(in: unpackDir)
        guard let validSource = sourceDir else {
            throw PluginInstallError.missingManifestAfterExtract
        }

        let destDir = pluginsDirectory.appendingPathComponent(entry.id)
        try fm.createDirectory(at: pluginsDirectory, withIntermediateDirectories: true)
        if fm.fileExists(atPath: destDir.path) {
            try fm.removeItem(at: destDir)
        }
        try fm.copyItem(at: validSource, to: destDir)
        return destDir
    }

    private static func locateManifestDirectory(in root: URL) -> URL? {
        let fm = FileManager.default
        if fm.fileExists(atPath: root.appendingPathComponent("manifest.json").path) {
            return root
        }
        guard let children = try? fm.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }
        for child in children {
            if fm.fileExists(atPath: child.appendingPathComponent("manifest.json").path) {
                return child
            }
        }
        return nil
    }
}
