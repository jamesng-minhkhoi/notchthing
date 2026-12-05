import AppKit
import SwiftUI

struct SettingsLocalMCPPane: View {
    let pluginRuntime: PluginRuntimeCoordinator
    @State private var copied = false
    @State private var reloaded = false
    @State private var lastTestResult: String?

    @State private var revealed = false

    static func config(port: UInt16, token: String) -> String {
        """
        {
          "mcpServers": {
            "notchthing": {
              "url": "http://127.0.0.1:\(port)/mcp",
              "headers": {
                "Authorization": "Bearer \(token)"
              }
            }
          }
        }
        """
    }

    /// Bearer token as shown at rest: dots plus the last four characters.
    static func masked(_ token: String) -> String {
        String(repeating: "•", count: 12) + String(token.suffix(4))
    }

    private var token: String { pluginRuntime.mcpServer.bearerToken }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SettingsSection(title: "Local MCP server") {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Local MCP server",
                        subtitle: "Localhost only · 127.0.0.1:\(pluginRuntime.mcpServer.port) · for Claude Code, Codex and Cursor."
                    ) {
                        Toggle("Enable Local MCP Server", isOn: Bindable(pluginRuntime).mcpEnabled)
                            .labelsHidden()
                            .toggleStyle(.settingsSwitch)
                            .focusEffectDisabled()
                    }

                    SettingsRow(title: "Access token", subtitle: revealed ? token : Self.masked(token)) {
                        HStack(spacing: 8) {
                            SettingsSecondaryPill(title: revealed ? "Hide" : "Reveal") {
                                withAnimation(MagnetiteMotion.snap) { revealed.toggle() }
                            }
                            SettingsSecondaryPill(title: copied ? "Copied ✓" : "Copy config") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(Self.config(port: pluginRuntime.mcpServer.port, token: token), forType: .string)
                                withAnimation(MagnetiteMotion.snap) { copied = true }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                    withAnimation(MagnetiteMotion.snap) { copied = false }
                                }
                            }
                        }
                        .focusEffectDisabled()
                    }

                    SettingsRow(
                        title: "Verify connection",
                        subtitle: lastTestResult ?? "Send a test payload to an active MCP-enabled plugin",
                        isLast: true
                    ) {
                        SettingsSecondaryPill(title: "Send Test") {
                            if let target = pluginRuntime.host.manifests.first(where: {
                                pluginRuntime.isPluginEnabled($0.id) && $0.permissions.contains(.mcp) && !($0.mcpTools ?? []).isEmpty
                            }),
                               let tool = target.mcpTools?.first {
                                let res = pluginRuntime.host.callMCPTool(
                                    pluginId: target.id,
                                    toolName: tool.name,
                                    argsJSON: "{}"
                                )
                                pluginRuntime.activeTabId = target.id
                                lastTestResult = "✓ \(target.shortName).\(tool.name): \(res)"
                            } else {
                                lastTestResult = "Enable an MCP-capable plugin in Plugins to test."
                            }
                        }
                        .focusEffectDisabled()
                    }
                }
            }

            SettingsSection(title: "Plugin development") {
                SettingsGroupBox {
                    SettingsRow(
                        title: "DevPlugins folder",
                        subtitle: "Saves reload automatically in under 20 ms"
                    ) {
                        HStack(spacing: 8) {
                            SettingsSecondaryPill(title: "Open Folder") {
                                NSWorkspace.shared.open(pluginRuntime.devPluginsDirectory)
                            }
                            .focusEffectDisabled()

                            SettingsSecondaryPill(title: reloaded ? "Reloaded ✓" : "Reload Now") {
                                pluginRuntime.reloadDevPlugins()
                                withAnimation(MagnetiteMotion.snap) { reloaded = true }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                                    withAnimation(MagnetiteMotion.snap) { reloaded = false }
                                }
                            }
                            .focusEffectDisabled()

                            if !pluginRuntime.host.devLogs.isEmpty {
                                SettingsSecondaryPill(title: "Clear") {
                                    pluginRuntime.host.clearDevLogs()
                                }
                                .focusEffectDisabled()
                            }
                        }
                    }

                    Group {
                        if pluginRuntime.host.devLogs.isEmpty {
                            Text("No console.log or JS error events yet.")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(SettingsPalette.muted)
                        } else {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(pluginRuntime.host.devLogs.suffix(8)) { entry in
                                    Text("[\(entry.level.uppercased())] \(entry.pluginId): \(entry.message)")
                                        .font(.system(size: 10.5, design: .monospaced))
                                        .foregroundStyle(entry.level == "error" ? SettingsPalette.error : SettingsPalette.ink)
                                        .lineLimit(2)
                                }
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(SettingsPalette.paper.opacity(0.6))
                }
            }
        }
    }
}
