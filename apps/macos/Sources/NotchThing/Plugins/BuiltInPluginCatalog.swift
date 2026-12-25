import Foundation

public struct RegistryEntry: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let shortName: String?
    public let author: String
    public let official: Bool?
    public let builtIn: Bool?
    public let description: String
    public let repo: String
    public let path: String?
    public let latestVersion: String
    public let minHostVersion: String
    public let permissions: [PluginPermission]
    public let dropTypes: [DropType]?
    public let downloadUrl: String?
    public let sha256: String?
    public let originLabel: String?

    nonisolated public init(
        id: String,
        name: String,
        shortName: String?,
        author: String,
        official: Bool?,
        builtIn: Bool?,
        description: String,
        repo: String,
        path: String?,
        latestVersion: String,
        minHostVersion: String,
        permissions: [PluginPermission],
        dropTypes: [DropType]?,
        downloadUrl: String? = nil,
        sha256: String? = nil,
        originLabel: String? = nil
    ) {
        self.id = id
        self.name = name
        self.shortName = shortName
        self.author = author
        self.official = official
        self.builtIn = builtIn
        self.description = description
        self.repo = repo
        self.path = path
        self.latestVersion = latestVersion
        self.minHostVersion = minHostVersion
        self.permissions = permissions
        self.dropTypes = dropTypes
        self.downloadUrl = downloadUrl
        self.sha256 = sha256
        self.originLabel = originLabel
    }

    nonisolated public func withFeedOverride(official: Bool?, originLabel: String?) -> RegistryEntry {
        RegistryEntry(
            id: id, name: name, shortName: shortName, author: author,
            official: official, builtIn: builtIn, description: description,
            repo: repo, path: path, latestVersion: latestVersion,
            minHostVersion: minHostVersion, permissions: permissions,
            dropTypes: dropTypes, downloadUrl: downloadUrl, sha256: sha256,
            originLabel: originLabel
        )
    }

    nonisolated public func withOriginLabel(_ label: String?) -> RegistryEntry {
        withFeedOverride(official: official, originLabel: label)
    }
}

public struct RegistryResponse: Codable, Sendable {
    public let schemaVersion: Int
    public let updatedAt: String
    public let plugins: [RegistryEntry]
}

public enum BuiltInPluginCatalog {
    private static let customRegistryKey = "nt.customRegistryURLs"

    public static let registryURL = URL(
        string: "https://raw.githubusercontent.com/jamesng-minhkhoi/notchthing-registry/main/registry.json"
    )

    public static func savedCustomRegistryURLs() -> [URL] {
        let raw = UserDefaults.standard.stringArray(forKey: customRegistryKey) ?? []
        return raw.compactMap { URL(string: $0) }.filter { $0.scheme?.lowercased() == "https" }
    }

    public static func addCustomRegistryURL(_ url: URL) {
        guard url.scheme?.lowercased() == "https" else { return }
        var list = UserDefaults.standard.stringArray(forKey: customRegistryKey) ?? []
        if !list.contains(url.absoluteString) {
            list.append(url.absoluteString)
            UserDefaults.standard.set(list, forKey: customRegistryKey)
        }
    }

    public static func removeCustomRegistryURL(_ url: URL) {
        var list = UserDefaults.standard.stringArray(forKey: customRegistryKey) ?? []
        list.removeAll { $0 == url.absoluteString }
        UserDefaults.standard.set(list, forKey: customRegistryKey)
    }

    public static func fetchRemoteFeed(at url: URL) async throws -> [RegistryEntry] {
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard (200...299).contains(code) else {
            throw PluginInstallError.downloadFailed(code)
        }
        let decoded = try JSONDecoder().decode(RegistryResponse.self, from: data)
        let label = url.host ?? "Custom Registry"
        let isOfficialFeed = (url.absoluteString == registryURL?.absoluteString)
        return decoded.plugins.map { entry in
            let trustedOfficial = isOfficialFeed && (entry.official == true)
            return entry.withFeedOverride(
                official: trustedOfficial,
                originLabel: trustedOfficial ? nil : label
            )
        }
    }

    public static func fetchRegistry(extraLocal: [RegistryEntry] = []) async -> [RegistryEntry] {
        guard Edition.allowsCommunityPlugins else { return fallbackEntries }
        var merged = fallbackEntries
        if let url = registryURL, let official = try? await fetchRemoteFeed(at: url) {
            merged = mergeRegistry(bundled: merged, remote: official, allowOfficialOverrides: true)
        }
        for customURL in savedCustomRegistryURLs() {
            if let feedEntries = try? await fetchRemoteFeed(at: customURL) {
                merged = mergeRegistry(bundled: merged, remote: feedEntries, allowOfficialOverrides: false)
            }
        }
        return mergeRegistry(bundled: merged, remote: extraLocal, allowOfficialOverrides: false)
    }

    public static func locallyInstalledEntries(in pluginsRoot: URL) -> [RegistryEntry] {
        let fm = FileManager.default
        guard let dirs = try? fm.contentsOfDirectory(
            at: pluginsRoot,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        return dirs.compactMap { dir in
            let manifestURL = dir.appendingPathComponent("manifest.json")
            guard let data = try? Data(contentsOf: manifestURL),
                  let manifest = try? JSONDecoder().decode(PluginManifest.self, from: data) else {
                return nil
            }
            return RegistryEntry(
                id: manifest.id,
                name: manifest.name,
                shortName: manifest.shortName,
                author: manifest.author.isEmpty ? "Community" : manifest.author,
                official: false,
                builtIn: false,
                description: manifest.description.isEmpty ? "Installed plugin" : manifest.description,
                repo: manifest.repository.isEmpty ? "Local install" : manifest.repository,
                path: nil,
                latestVersion: manifest.version,
                minHostVersion: manifest.minHostVersion.isEmpty ? "2.0.0" : manifest.minHostVersion,
                permissions: manifest.permissions,
                dropTypes: manifest.dropTypes,
                originLabel: manifest.repository.isEmpty ? "Installed" : manifest.repository
            )
        }
    }

    /// Merges remote registry entries on top of bundled entries without ever dropping
    /// or downgrading bundled first-party plugins when the remote registry lags behind,
    /// and never letting custom or non-official entries overwrite official built-ins.
    public static func mergeRegistry(
        bundled: [RegistryEntry],
        remote: [RegistryEntry],
        allowOfficialOverrides: Bool = true
    ) -> [RegistryEntry] {
        var result = bundled
        var indexById: [String: Int] = [:]
        for (idx, entry) in result.enumerated() {
            indexById[entry.id] = idx
        }
        for entry in remote {
            if let existingIdx = indexById[entry.id] {
                let existing = result[existingIdx]
                let isProtectedOfficial = existing.official == true && (!allowOfficialOverrides || entry.official != true)
                if !isProtectedOfficial,
                   PluginInstallerService.isNewerVersion(entry.latestVersion, than: existing.latestVersion) {
                    result[existingIdx] = entry
                }
            } else {
                indexById[entry.id] = result.count
                result.append(entry)
            }
        }
        return result
    }

    public static let officialBuiltInIDs: Set<String> = Set(
        fallbackEntries.filter { $0.official == true }.map(\.id)
    )

    public static func isBundledOfficial(id: String) -> Bool {
        officialBuiltInIDs.contains(id)
    }

    public static let musicManifest = PluginManifest(
        id: "com.notchthing.music",
        name: "Music Stash",
        shortName: "Music",
        icon: "music.note",
        version: "1.0.0",
        minHostVersion: "2.0.0",
        author: "notchthing",
        repository: "jamesng-minhkhoi/notchthing",
        description: "Drop YouTube, Spotify, SoundCloud links or local audio straight into your notch.",
        entry: "",
        permissions: [.files],
        allowedDomains: nil,
        processMatch: nil,
        dropTypes: [.url, .audio],
        preferences: [
            PluginPreferenceSpec(
                key: "eqStyle",
                title: "Equalizer",
                description: "4-bar indicator style while playing",
                type: "select",
                defaultValue: .string("mono"),
                options: ["mono", "tinted", "off"],
                optionLabels: ["mono": "Green", "tinted": "Album tint", "off": "Off"]
            )
        ],
        commands: nil,
        collapsed: nil,
        mcpTools: nil
    )

    /// Resolves Music Stash's equalizer style from plugin storage, migrating any legacy global `nmp.eqStyle` once.
    public static func resolveEqualizerStyle(
        storageStore: PluginStorageStore,
        defaults: UserDefaults = .standard
    ) -> String {
        let pluginId = musicManifest.id
        if let legacy = defaults.string(forKey: "nmp.eqStyle") {
            if storageStore.getValue(pluginId: pluginId, key: "eqStyle") == nil {
                storageStore.setPreference(pluginId: pluginId, key: "eqStyle", value: .string(legacy))
            }
            defaults.removeObject(forKey: "nmp.eqStyle")
        }
        let prefs = storageStore.allPreferences(pluginId: pluginId, specs: musicManifest.preferences ?? [])
        if case .string(let value) = prefs["eqStyle"] { return value }
        return "mono"
    }

    public static let fallbackEntries: [RegistryEntry] = [
        RegistryEntry(
            id: "com.notchthing.music",
            name: "Music Stash",
            shortName: "Music",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Drop YouTube, Spotify, SoundCloud links or local audio straight into your notch.",
            repo: "jamesng-minhkhoi/notchthing",
            path: nil,
            latestVersion: "1.0.0",
            minHostVersion: "2.0.0",
            permissions: [.files],
            dropTypes: [.url, .audio]
        ),
        RegistryEntry(
            id: "com.notchthing.focus-timer",
            name: "Focus Timer",
            shortName: "Focus",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "NotchOwl-style Pomodoro countdown beside the closed notch with quick +5m and pause controls.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/focus-timer",
            latestVersion: "1.2.0",
            minHostVersion: "2.6.0",
            permissions: [.notifications, .mcp],
            dropTypes: []
        ),
        RegistryEntry(
            id: "com.notchthing.agent-monitor",
            name: "AI Agent Monitor",
            shortName: "Agents",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Auto-detects Antigravity, Claude Code, Codex, Cursor, OpenCode & Pi, with live status, plan, and Claude's 5-hour and weekly limits.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/agent-monitor",
            latestVersion: "2.5.0",
            minHostVersion: "2.6.0",
            permissions: [.mcp, .notifications, .processes, .clipboard],
            dropTypes: []
        ),
        RegistryEntry(
            id: "com.notchthing.file-shelf",
            name: "Pocket",
            shortName: "Pocket",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Unified drag-and-drop & clipboard pocket with 2x2 Visual Mosaic, Stacked Deck, Quick Look, and AirDrop.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/file-shelf",
            latestVersion: "2.3.0",
            minHostVersion: "2.4.0",
            permissions: [.files, .clipboard],
            dropTypes: [.file, .image, .text, .url]
        ),
        RegistryEntry(
            id: "com.notchthing.quick-notes",
            name: "Quick Notes",
            shortName: "Notes",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Two-way macOS Apple Notes sync in your notch — capture directly to Notes.app and browse recent notes.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/quick-notes",
            latestVersion: "2.2.0",
            minHostVersion: "2.6.0",
            permissions: [.notes, .clipboard],
            dropTypes: [.text]
        ),
        RegistryEntry(
            id: "com.notchthing.world-clock",
            name: "World Clock",
            shortName: "Clock",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "Glanceable time zones for remote teams — customize cities and 24-hour format in Settings.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/world-clock",
            latestVersion: "1.2.0",
            minHostVersion: "2.6.0",
            permissions: [],
            dropTypes: []
        ),
        RegistryEntry(
            id: "com.notchthing.habit-tracker",
            name: "Habit Tracker",
            shortName: "Habits",
            author: "notchthing",
            official: true,
            builtIn: false,
            description: "HabitKit-inspired daily habit check-ins, streaks, and 26-week heatmaps right in your notch.",
            repo: "jamesng-minhkhoi/notchthing",
            path: "plugins/habit-tracker",
            latestVersion: "1.2.0",
            minHostVersion: "2.3.0",
            permissions: [.mcp],
            dropTypes: []
        )
    ]
    /// Seeds bundled reference SDK plugins into Application Support from Bundle resources or repo plugins/.
    public static func ensureBundledPluginsInstalled(in pluginsRoot: URL) {
        guard let sourceRoot = bundlePluginsRoot() ?? repoPluginsRoot() else { return }
        try? FileManager.default.createDirectory(at: pluginsRoot, withIntermediateDirectories: true)
        for shortFolder in bundledFolders {
            let srcDir = sourceRoot.appendingPathComponent(shortFolder)
            let srcManifest = srcDir.appendingPathComponent("manifest.json")
            let srcScript = srcDir.appendingPathComponent("plugin.js")
            guard let manifestText = try? String(contentsOf: srcManifest, encoding: .utf8),
                  let scriptText = try? String(contentsOf: srcScript, encoding: .utf8) else {
                continue
            }
            let destDir = pluginsRoot.appendingPathComponent("com.notchthing." + shortFolder)
            let destManifest = destDir.appendingPathComponent("manifest.json")
            let destScript = destDir.appendingPathComponent("plugin.js")
            let shouldSeed: Bool
            if !FileManager.default.fileExists(atPath: destManifest.path)
                || !FileManager.default.fileExists(atPath: destScript.path) {
                shouldSeed = true
            } else if let diskData = try? Data(contentsOf: destManifest),
                      let diskManifest = try? JSONDecoder().decode(PluginManifest.self, from: diskData),
                      let srcData = manifestText.data(using: .utf8),
                      let bundledManifest = try? JSONDecoder().decode(PluginManifest.self, from: srcData) {
                if PluginInstallerService.isNewerVersion(diskManifest.version, than: bundledManifest.version) {
                    shouldSeed = false
                } else {
                    let diskManifestText = (try? String(contentsOf: destManifest, encoding: .utf8)) ?? ""
                    let diskScriptText = (try? String(contentsOf: destScript, encoding: .utf8)) ?? ""
                    shouldSeed = (diskManifestText != manifestText) || (diskScriptText != scriptText)
                }
            } else {
                shouldSeed = true
            }
            guard shouldSeed else { continue }
            try? FileManager.default.createDirectory(at: destDir, withIntermediateDirectories: true)
            try? manifestText.write(to: destManifest, atomically: true, encoding: .utf8)
            try? scriptText.write(to: destScript, atomically: true, encoding: .utf8)
        }
    }

    private static let bundledFolders = [
        "focus-timer", "agent-monitor", "file-shelf", "quick-notes", "world-clock", "habit-tracker"
    ]

    private static func bundlePluginsRoot() -> URL? {
        guard let res = Bundle.main.resourceURL?.appendingPathComponent("plugins"),
              FileManager.default.fileExists(atPath: res.appendingPathComponent("file-shelf/plugin.js").path) else {
            return nil
        }
        return res
    }

    private static func repoPluginsRoot() -> URL? {
        var dir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        for _ in 0..<4 {
            let candidate = dir.appendingPathComponent("plugins")
            if FileManager.default.fileExists(atPath: candidate.appendingPathComponent("file-shelf/plugin.js").path) {
                return candidate
            }
            dir = dir.deletingLastPathComponent()
        }
        return nil
    }
}
