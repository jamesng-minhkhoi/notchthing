import SwiftUI
import UniformTypeIdentifiers

struct SettingsAddPluginSheet: View {
    let pluginRuntime: PluginRuntimeCoordinator
    let initialInput: String?
    var expectedSHA256: String?
    let onStaged: (StagedPluginInstall) -> Void
    let onSubscribed: (String) -> Void
    let onCancel: () -> Void

    @State private var sourceInput: String = ""
    @State private var isLoading = false
    @State private var isDropTargeted = false
    @State private var errorMessage: String?

    private var detectedKind: PluginSourceInputKind? {
        PluginSourceInputKind.classify(sourceInput)
    }

    private var defaultRegistryURLString: String {
        BuiltInPluginCatalog.registryURL?.absoluteString
            ?? "https://raw.githubusercontent.com/jamesng-minhkhoi/notchthing-registry/main/registry.json"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            inputField
            sourceSelectorTrack
            dropSurface
            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 11.5))
                    .foregroundStyle(MagnetiteColor.error)
                    .lineLimit(2)
            }
            footer
        }
        .padding(22)
        .frame(width: 400)
        .background(SettingsPalette.paper)
        .preferredColorScheme(.dark)
        .onAppear {
            if let initialInput, !initialInput.isEmpty, sourceInput.isEmpty {
                sourceInput = initialInput
            } else if sourceInput.isEmpty {
                sourceInput = defaultRegistryURLString
            }
        }
    }

    private var header: some View {
        HStack {
            Text("Add Plugin")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(MagnetiteColor.textPrimary)
            Spacer()
            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .frame(width: 24, height: 24)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .accessibilityLabel("Close")
        }
    }

    private var inputField: some View {
        HStack(spacing: 8) {
            Image(systemName: "link")
                .font(.system(size: 12))
                .foregroundStyle(MagnetiteColor.textMuted)
            TextField("owner/repo, .zip URL, or registry.json", text: $sourceInput)
                .textFieldStyle(.plain)
                .font(.system(size: 12.5))
                .foregroundStyle(MagnetiteColor.textPrimary)
                .focusEffectDisabled()
                .onSubmit { submitInput() }
            if !sourceInput.isEmpty && !isLoading {
                Button {
                    sourceInput = ""
                    errorMessage = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(MagnetiteColor.textMuted)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .accessibilityLabel("Clear input")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.36), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var sourceSelectorTrack: some View {
        HStack(spacing: 4) {
            sourceTile(title: "GitHub", symbol: "chevron.left.forwardslash.chevron.right", active: isGitHubSelected) {
                sourceInput = "owner/plugin-repo"
                errorMessage = nil
            }
            sourceTile(title: ".zip URL", symbol: "arrow.down.doc", active: isZipSelected) {
                sourceInput = "https://example.com/plugin.zip"
                errorMessage = nil
            }
            sourceTile(title: "Registry", symbol: "tray.full", active: isRegistrySelected) {
                sourceInput = defaultRegistryURLString
                errorMessage = nil
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private var isGitHubSelected: Bool {
        if case .githubRepo = detectedKind { return true }
        return false
    }

    private var isZipSelected: Bool {
        if case .zipBundle = detectedKind { return true }
        return false
    }

    private var isRegistrySelected: Bool {
        if case .registryFeed = detectedKind { return true }
        return false
    }

    private func sourceTile(title: String, symbol: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(active ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                Text(title)
                    .font(.system(size: 11, weight: active ? .semibold : .medium))
                    .foregroundStyle(active ? MagnetiteColor.textPrimary : MagnetiteColor.textMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(active ? Color.white.opacity(0.14) : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
    }

    private var dropSurface: some View {
        Button(action: pickLocalBundle) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.down.circle")
                    .font(.system(size: 16))
                    .foregroundStyle(isDropTargeted ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                Text("Drop .zip or folder")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(isDropTargeted ? MagnetiteColor.textPrimary : MagnetiteColor.textSecondary)
                Spacer()
                Text("Browse")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(MagnetiteColor.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.09), in: Capsule())
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.white.opacity(isDropTargeted ? 0.11 : 0.05))
            )
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDropProviders(providers)
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            SoftPillButton(title: "Cancel", action: onCancel)
            Button(action: submitInput) {
                HStack(spacing: 6) {
                    if isLoading {
                        ProgressView().controlSize(.mini).tint(.black)
                    }
                    Text(isLoading ? "Checking…" : "Continue")
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.white.opacity(detectedKind == nil || isLoading ? 0.35 : 1), in: Capsule())
            }
            .buttonStyle(MagnetiteTabButtonStyle(pressedScale: 0.96))
            .focusEffectDisabled()
            .disabled(detectedKind == nil || isLoading)
        }
    }
}

private extension SettingsAddPluginSheet {
    func submitInput() {
        guard let kind = detectedKind, !isLoading else { return }
        errorMessage = nil
        isLoading = true
        Task { @MainActor in
            defer { isLoading = false }
            do {
                if case .registryFeed(let feedURL) = kind {
                    let count = try await pluginRuntime.subscribeRegistryFeed(feedURL)
                    let label = feedURL.host ?? "registry"
                    onSubscribed("Added \(count) plugin\(count == 1 ? "" : "s") from \(label)")
                } else if case .githubRepo(let owner, let repo) = kind {
                    do {
                        let trimmed = sourceInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        let matchedSHA = trimmed == initialInput?.trimmingCharacters(in: .whitespacesAndNewlines) ? expectedSHA256 : nil
                        let staged = try await CommunityPluginImportService.prepareDirectInstall(
                            input: sourceInput,
                            expectedSHA256: matchedSHA
                        )
                        onStaged(staged)
                    } catch {
                        if let rawFeed = URL(string: "https://raw.githubusercontent.com/\(owner)/\(repo)/main/registry.json"),
                           let count = try? await pluginRuntime.subscribeRegistryFeed(rawFeed) {
                            onSubscribed("Added \(count) plugin\(count == 1 ? "" : "s") from \(owner)/\(repo)")
                        } else {
                            throw error
                        }
                    }
                } else {
                    let trimmed = sourceInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    let matchedSHA = trimmed == initialInput?.trimmingCharacters(in: .whitespacesAndNewlines) ? expectedSHA256 : nil
                    let staged = try await CommunityPluginImportService.prepareDirectInstall(
                        input: sourceInput,
                        expectedSHA256: matchedSHA
                    )
                    onStaged(staged)
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func pickLocalBundle() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.zip, .folder]
        panel.prompt = "Select"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        stageLocalURL(url)
    }

    func handleDropProviders(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) })
        else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil)
            else { return }
            Task { @MainActor in
                stageLocalURL(url)
            }
        }
        return true
    }

    func stageLocalURL(_ url: URL) {
        errorMessage = nil
        do {
            let staged = try pluginRuntime.prepareLocalInstall(url: url)
            onStaged(staged)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
