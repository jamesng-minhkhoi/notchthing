import Foundation
import Network

/// Localhost-only (127.0.0.1) HTTP JSON-RPC 2.0 MCP server for AI agents (Claude Code, Codex, Cursor) and CLI tools.
public final class LocalMCPServer {
    public let port: UInt16
    public let bearerToken: String
    private let hostManager: PluginHostManager
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "com.notchthing.local-mcp")

    public init(
        port: UInt16 = 41920,
        bearerToken: String = LocalMCPServer.generateToken(),
        hostManager: PluginHostManager
    ) {
        self.port = port
        self.bearerToken = bearerToken
        self.hostManager = hostManager
    }

    public func start() throws {
        guard listener == nil else { return }
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { return }
        let params = NWParameters.tcp
        params.requiredLocalEndpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: nwPort)

        let newListener = try NWListener(using: params)
        let captureQueue = queue
        newListener.newConnectionHandler = { [weak self] connection in
            self?.handleConnection(connection, on: captureQueue)
        }
        newListener.start(queue: captureQueue)
        listener = newListener
    }

    public func stop() {
        listener?.cancel()
        listener = nil
    }

    nonisolated private func handleConnection(_ connection: NWConnection, on queue: DispatchQueue) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self, let data, let rawRequest = String(data: data, encoding: .utf8) else {
                connection.cancel()
                return
            }
            Task { @MainActor in
                let responseBody = self.handleRawHTTPRequest(rawRequest)
                let http = "HTTP/1.1 \(responseBody.status)\r\nContent-Type: application/json\r\nContent-Length: \(responseBody.body.utf8.count)\r\nConnection: close\r\n\r\n\(responseBody.body)"
                connection.send(content: http.data(using: .utf8), completion: .contentProcessed { _ in
                    connection.cancel()
                })
            }
        }
    }

    /// Processes an incoming HTTP JSON-RPC 2.0 MCP request; exposed for deterministic unit tests.
    public func handleRawHTTPRequest(_ raw: String) -> (status: String, body: String) {
        let parts = raw.components(separatedBy: "\r\n\r\n")
        let headerBlock = parts.first ?? ""
        let bodyText = parts.count > 1 ? parts.dropFirst().joined(separator: "\r\n\r\n") : ""

        let expectedAuth = "authorization: bearer \(bearerToken)".lowercased()
        let hasAuth = headerBlock
            .components(separatedBy: "\r\n")
            .contains { $0.lowercased().trimmingCharacters(in: .whitespaces) == expectedAuth }

        guard hasAuth else {
            return ("401 Unauthorized", #"{"jsonrpc":"2.0","error":{"code":-32001,"message":"Invalid or missing Bearer token"}}"#)
        }

        guard let bodyData = bodyText.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
              let method = json["method"] as? String else {
            return ("400 Bad Request", #"{"jsonrpc":"2.0","error":{"code":-32700,"message":"Invalid JSON-RPC payload"}}"#)
        }

        let rpcId: Any = json["id"] ?? 1

        if method == "initialize" {
            let result: [String: Any] = [
                "protocolVersion": "2024-11-05",
                "serverInfo": ["name": "notchthing-local-mcp", "version": "2.0.0"],
                "capabilities": ["tools": [:]]
            ]
            return ("200 OK", encodeRPC(id: rpcId, result: result))
        }

        if method == "tools/list" {
            let tools = hostManager.allMCPTools().map { item -> [String: Any] in
                [
                    "name": item.tool.name,
                    "description": item.tool.description,
                    "pluginId": item.pluginId
                ]
            }
            return ("200 OK", encodeRPC(id: rpcId, result: ["tools": tools]))
        }

        if method == "tools/call",
           let params = json["params"] as? [String: Any],
           let toolName = params["name"] as? String {
            let pluginId = params["pluginId"] as? String
            let argsObj = params["arguments"] ?? [:]
            let argsData = (try? JSONSerialization.data(withJSONObject: argsObj)) ?? Data("{}".utf8)
            let argsJSON = String(data: argsData, encoding: .utf8) ?? "{}"
            let resultText = hostManager.callMCPTool(pluginId: pluginId, toolName: toolName, argsJSON: argsJSON)
            let mcpResult: [String: Any] = [
                "content": [["type": "text", "text": resultText]]
            ]
            return ("200 OK", encodeRPC(id: rpcId, result: mcpResult))
        }

        return ("404 Not Found", #"{"jsonrpc":"2.0","error":{"code":-32601,"message":"Unsupported MCP method"}}"#)
    }

    private func encodeRPC(id: Any, result: [String: Any]) -> String {
        let envelope: [String: Any] = ["jsonrpc": "2.0", "id": id, "result": result]
        guard let data = try? JSONSerialization.data(withJSONObject: envelope),
              let str = String(data: data, encoding: .utf8) else {
            return #"{"jsonrpc":"2.0","result":{}}"#
        }
        return str
    }

    public static func generateToken() -> String {
        let raw = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        return "nt_live_\(raw.prefix(24))"
    }
}
