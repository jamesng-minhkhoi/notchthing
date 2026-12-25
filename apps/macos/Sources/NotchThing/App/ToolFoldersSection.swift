import AppKit
import SwiftUI

/// App Store edition only: macOS keeps an app away from other apps' files until the person shares them.
struct ToolFoldersSection: View {
    @State private var shared = ToolFoldersSection.sharedNames()

    var body: some View {
        SettingsSection(title: "AI tool files") {
            SettingsGroupBox {
                SettingsRow(
                    title: shared.isEmpty ? "Share your AI tool files" : "Shared: " + shared.joined(separator: ", "),
                    subtitle: "Shows your plan, limits and activity. They are read on this Mac and never sent anywhere.",
                    isLast: true
                ) {
                    SettingsSecondaryPill(title: shared.isEmpty ? "Choose…" : "Change…", action: choose)
                }
            }
        }
    }

    private static func sharedNames() -> [String] {
        LocalCLIUsageScanner.homeItems.filter { FileGrants.shared.has(URL.realHome.appendingPathComponent($0)) }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.directoryURL = .realHome
        panel.showsHiddenFiles = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = true
        panel.prompt = "Share"
        panel.message = "⌘-click the ones you use: " + LocalCLIUsageScanner.homeItems.joined(separator: ", ")
        guard panel.runModal() == .OK else { return }
        panel.urls.forEach(FileGrants.shared.remember)
        shared = Self.sharedNames()
        NotificationCenter.default.post(name: .toolFilesShared, object: nil)
    }
}

extension Notification.Name {
    static let toolFilesShared = Notification.Name("nt.toolFilesShared")
}
