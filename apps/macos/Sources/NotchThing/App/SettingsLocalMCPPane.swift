import AppKit
import SwiftUI

struct SettingsLocalMCPPane: View {
    let pluginRuntime: PluginRuntimeCoordinator
    @State private var copied = false
    @State private var lastTestResult: String?

    private var mcpConfigJSON: String {
        """
        {
          "mcpServers": {
            "notchthing": {
              "url": "http://127.0.0.1:\(pluginRuntime.mcpServer.port)/mcp",
              "headers": {
                "Authorization": "Bearer \(pluginRuntime.mcpServer.bearerToken)"
              }
            }
          }
        }
        """
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SettingsSection(
                title: "Local MCP & HTTP Bridge",
                footnote: "Bound strictly to 127.0.0.1. Lets Claude Code, Codex, Cursor, and CLI scripts push live progress or timers straight to your notch."
            ) {
                SettingsGroupBox {
                    SettingsRow(
                        title: "Enable Local MCP Server",
                        subtitle: "Listening on 127.0.0.1:\(pluginRuntime.mcpServer.port)",
                        isLast: true
                    ) {
                        Toggle("", isOn: Bindable(pluginRuntime).mcpEnabled)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .focusEffectDisabled()
                    }
                }
            }

            SettingsSection(title: "Claude Code / Cursor Configuration") {
                VStack(alignment: .leading, spacing: 10) {
                    Text(mcpConfigJSON)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .textSelection(.enabled)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.75)
                        )

                    HStack(spacing: 8) {
                        PrimaryPillButton(title: copied ? "Copied ✓" : "Copy Config") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(mcpConfigJSON, forType: .string)
                            copied = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
                        }
                        .focusEffectDisabled()

                        SoftPillButton(title: "Send Test MCP Push") {
                            let res = pluginRuntime.host.callMCPTool(
                                pluginId: "com.notchthing.agent-monitor",
                                toolName: "update_status",
                                argsJSON: #"{"agent":"Claude Code","message":"Build & tests green","progress":0.82,"done":false}"#
                            )
                            pluginRuntime.activeTabId = "com.notchthing.agent-monitor"
                            lastTestResult = res
                        }
                        .focusEffectDisabled()
                    }

                    if let lastTestResult {
                        Text("Response: \(lastTestResult)")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(MagnetiteColor.equalizerGreen)
                    }
                }
            }

            SettingsSection(
                title: "Plugin Developer Console & Hot-Reload",
                footnote: "Drop any in-development plugin folder into DevPlugins/ for automatic <20ms hot-reload on save."
            ) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        SoftPillButton(title: "Open DevPlugins Folder") {
                            NSWorkspace.shared.open(pluginRuntime.devPluginsDirectory)
                        }
                        .focusEffectDisabled()

                        SoftPillButton(title: "Reload Now") {
                            pluginRuntime.reloadDevPlugins()
                        }
                        .focusEffectDisabled()

                        Spacer()

                        if !pluginRuntime.host.devLogs.isEmpty {
                            SoftPillButton(title: "Clear Logs") {
                                pluginRuntime.host.clearDevLogs()
                            }
                            .focusEffectDisabled()
                        }
                    }

                    if pluginRuntime.host.devLogs.isEmpty {
                        Text("No console.log or JS error events yet.")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(MagnetiteColor.textMuted)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(pluginRuntime.host.devLogs.suffix(8)) { entry in
                                Text("[\(entry.level.uppercased())] \(entry.pluginId): \(entry.message)")
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundStyle(entry.level == "error" ? Color.red : Color.white.opacity(0.85))
                                    .lineLimit(2)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }
}
