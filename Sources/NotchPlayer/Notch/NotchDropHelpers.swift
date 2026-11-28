import SwiftUI
import UniformTypeIdentifiers

func bottomNotchShape(_ radius: CGFloat) -> UnevenRoundedRectangle {
    UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous)
}

struct NotchFolderHoldBar: View {
    let folders: [FolderRecord]
    let onDropProviders: ([NSItemProvider], String) -> Bool

    var body: some View {
        VStack(spacing: MagnetiteSpace.s2) {
            Text("Drop into folder…")
                .font(MagnetiteFont.rowSub)
                .foregroundStyle(MagnetiteColor.textSecondary)
            HStack(spacing: MagnetiteSpace.s2) {
                dropPill(LibraryStore.defaultFolder, isPrimary: true)
                ForEach(folders.prefix(4)) { folder in
                    dropPill(folder.name, isPrimary: false)
                }
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .frame(width: 340)
        .background(NotchHUDBackground())
        .clipShape(
            UnevenRoundedRectangle(
                bottomLeadingRadius: MagnetiteRadius.hud,
                bottomTrailingRadius: MagnetiteRadius.hud,
                style: .continuous
            )
        )
    }

    private func dropPill(_ name: String, isPrimary: Bool) -> some View {
        SoftPillButton(title: name, isSelected: isPrimary) {}
            .onDrop(of: [.url, .fileURL, .utf8PlainText], isTargeted: nil) { providers in
                onDropProviders(providers, name)
            }
    }
}

struct NotchToastBanner: View {
    let title: String
    let subtitle: String?

    var body: some View {
        HStack(spacing: MagnetiteSpace.s3) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(MagnetiteColor.success)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(MagnetiteFont.rowTitle).foregroundStyle(MagnetiteColor.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(MagnetiteFont.rowSub)
                        .foregroundStyle(MagnetiteColor.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer()
        }
        .padding(.horizontal, MagnetiteSpace.s4)
        .frame(width: 300, height: 52)
        .background(NotchHUDBackground())
        .clipShape(
            UnevenRoundedRectangle(
                bottomLeadingRadius: MagnetiteRadius.hud,
                bottomTrailingRadius: MagnetiteRadius.hud,
                style: .continuous
            )
        )
    }
}

struct NotchHUDBackground: View {
    var body: some View {
        if MagnetiteMotion.reduceTransparency {
            LinearGradient(colors: [MagnetiteColor.hudTop, MagnetiteColor.hudBottom], startPoint: .top, endPoint: .bottom)
        } else {
            ZStack {
                VisualEffectBackdrop(material: .hudWindow, cornerRadius: MagnetiteRadius.hud)
                LinearGradient(colors: [MagnetiteColor.hudTop, MagnetiteColor.hudBottom], startPoint: .top, endPoint: .bottom)
            }
        }
    }
}

enum NotchDropLoader {
    static func loadURLs(
        from providers: [NSItemProvider],
        folder: String,
        onLoaded: @escaping @MainActor @Sendable ([URL], String) -> Void
    ) {
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { item, _ in
                    if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                        Task { @MainActor in onLoaded([url], folder) }
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.url.identifier) { item, _ in
                    if let url = item as? URL {
                        Task { @MainActor in onLoaded([url], folder) }
                    } else if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                        Task { @MainActor in onLoaded([url], folder) }
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.utf8PlainText.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.utf8PlainText.identifier) { item, _ in
                    let text: String? = (item as? String) ?? (item as? Data).flatMap { String(data: $0, encoding: .utf8) }
                    if let text, let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        Task { @MainActor in onLoaded([url], folder) }
                    }
                }
            }
        }
    }
}
