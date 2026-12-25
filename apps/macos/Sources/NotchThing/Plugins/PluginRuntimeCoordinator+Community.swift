import Foundation

/// Plugins that come from outside the app.
extension PluginRuntimeCoordinator {
    static func mayRun(_ id: String) -> Bool {
        Edition.allowsCommunityPlugins || BuiltInPluginCatalog.isBundledOfficial(id: id)
    }

    private func requireCommunityPlugins() throws {
        guard Edition.allowsCommunityPlugins else { throw PluginInstallError.notAllowedHere }
    }

    public func subscribeRegistryFeed(_ url: URL) async throws -> Int {
        try requireCommunityPlugins()
        let fetched = try await BuiltInPluginCatalog.fetchRemoteFeed(at: url)
        BuiltInPluginCatalog.addCustomRegistryURL(url)
        await refreshRegistry()
        return fetched.count
    }

    public func prepareDirectInstall(input: String) async throws -> StagedPluginInstall {
        try requireCommunityPlugins()
        return try await CommunityPluginImportService.prepareDirectInstall(input: input)
    }

    public func prepareLocalInstall(url: URL) throws -> StagedPluginInstall {
        try requireCommunityPlugins()
        return try CommunityPluginImportService.prepareLocalInstall(url: url)
    }

    public func commitStagedInstall(_ staged: StagedPluginInstall, approvedPermissions: [PluginPermission]) throws {
        try requireCommunityPlugins()
        _ = try CommunityPluginImportService.commitStagedInstall(staged, into: pluginsDirectory)
        let declined = staged.entry.permissions.filter { !approvedPermissions.contains($0) }
        registryEntries = BuiltInPluginCatalog.mergeRegistry(bundled: registryEntries, remote: [staged.entry])
        setPluginEnabled(staged.entry.id, enabled: true, approvedPermissions: approvedPermissions, declinedPermissions: declined)
    }
}
