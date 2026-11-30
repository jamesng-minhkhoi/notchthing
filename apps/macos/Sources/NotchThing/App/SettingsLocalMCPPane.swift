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
        }
    }
}
