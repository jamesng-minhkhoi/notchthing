import AppKit
import SwiftUI

/// App Store edition only: its files live in a private folder, so a library from another copy has to be brought in.
struct LibraryImportSection: View {
    @State private var isReady = false
    @State private var problem: String?

    var body: some View {
        SettingsSection(title: "Bring your things over", footnote: problem) {
            SettingsGroupBox {
                SettingsRow(
                    title: isReady ? "Ready. Quit and open NotchThing again" : "Copy from another NotchThing",
                    subtitle: isReady ? "Your songs and plugin data will be there." : "Songs, habits, Pocket and your own styles. The other copy isn’t changed."
                ) {
                    if isReady {
                        SettingsPrimaryPill(title: "Quit") { NSApp.terminate(nil) }
                    } else {
                        SettingsSecondaryPill(title: "Choose…", action: chooseLibrary)
                    }
                }
                SettingsRow(title: "Share your music folder", subtitle: "Songs you copied over play once NotchThing may open them.", isLast: true) {
                    SettingsSecondaryPill(title: "Choose…", action: shareMusic)
                }
            }
        }
    }

    private func chooseLibrary() {
        let panel = folderPanel(prompt: "Copy", message: "Choose the NotchThing folder in Library › Application Support.")
        panel.showsHiddenFiles = true
        panel.directoryURL = .realHome.appendingPathComponent("Library/Application Support/NotchThing")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try LibraryImport.stage(from: url, root: LibraryImport.defaultRoot)
            isReady = true
            problem = nil
        } catch LibraryImport.Failure.notNotchThing {
            problem = "That folder has no NotchThing library. Choose the one named NotchThing."
        } catch {
            problem = "Couldn’t copy it. Check that your disk isn’t full, then try again."
        }
    }

    private func shareMusic() {
        let panel = folderPanel(prompt: "Share", message: "Choose the folder your songs are in.")
        panel.directoryURL = .realHome.appendingPathComponent("Music")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        FileGrants.shared.remember(url)
    }

    private func folderPanel(prompt: String, message: String) -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = prompt
        panel.message = message
        return panel
    }
}
