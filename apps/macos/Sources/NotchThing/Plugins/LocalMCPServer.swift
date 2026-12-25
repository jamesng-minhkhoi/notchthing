import Foundation
import Network

/// Localhost-only (127.0.0.1) HTTP JSON-RPC 2.0 MCP server for AI agents (Claude Code, Codex, Cursor) and CLI tools.
public final class LocalMCPServer {
    private nonisolated static let maxRequestBytes = 262_144
    private nonisolated static let headerTerminator = Data([0x0D, 0x0A, 0x0D, 0x0A])

    private final class ConnectionBuffer: @unchecked Sendable {
        nonisolated(unsafe) var data = Data()
        nonisolated(unsafe) var isCompleted = false
        nonisolated(unsafe) var timeoutWork: DispatchWorkItem?
    }

    /// A test build next to the installed app names its own port in Info.plist.
    nonisolated static let configuredPort = (Bundle.main.infoDictionary?["NTMCPPort"] as? NSNumber)?.uint16Value ?? 41920

    public let port: UInt16
    public let bearerToken: String
    private let hostManager: PluginHostManager
    private let stateLock = NSLock()
    nonisolated(unsafe) private var listener: NWListener?
    nonisolated(unsafe) private var activeConnections: [ObjectIdentifier: NWConnection] = [:]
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

    deinit {
        stop()
    }

    public func start() throws {
        stateLock.lock()
        let alreadyRunning = listener != nil
        stateLock.unlock()
        guard !alreadyRunning else { return }
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { return }
        let params = NWParameters.tcp
        params.requiredLocalEndpoint = NWEndpoint.hostPort(host: "127.0.0.1", port: nwPort)

        let newListener = try NWListener(using: params)
        let captureQueue = queue
        newListener.newConnectionHandler = { [weak self] connection in
            self?.handleConnection(connection, on: captureQueue)
        }
        stateLock.lock()
        listener = newListener
        stateLock.unlock()
        newListener.start(queue: captureQueue)
    }

    nonisolated public func stop() {
        stateLock.lock()
        let activeListener = listener
        listener = nil
        let connections = Array(activeConnections.values)
        activeConnections.removeAll()
        stateLock.unlock()

        activeListener?.cancel()
        for conn in connections {
            conn.cancel()
        }
    }

    nonisolated private func trackConnection(_ connection: NWConnection) {
        stateLock.lock()
        activeConnections[ObjectIdentifier(connection)] = connection
        stateLock.unlock()
    }

    nonisolated private func untrackConnection(_ connection: NWConnection) {
        stateLock.lock()
        activeConnections.removeValue(forKey: ObjectIdentifier(connection))
        stateLock.unlock()
    }

    nonisolated private func handleConnection(_ connection: NWConnection, on queue: DispatchQueue) {
        trackConnection(connection)
        connection.start(queue: queue)

        let state = ConnectionBuffer()
        let timeoutWork = DispatchWorkItem { [weak self, weak connection] in
            guard !state.isCompleted, let connection else { return }
            state.isCompleted = true
            self?.untrackConnection(connection)
            connection.cancel()
        }
        state.timeoutWork = timeoutWork
        queue.asyncAfter(deadline: .now() + 10, execute: timeoutWork)
        receiveNext(connection, state: state)
    }

    nonisolated private func sendAndClose(
        _ connection: NWConnection,
        state: ConnectionBuffer,
        status: String,
        body: String
    ) {
        state.isCompleted = true
        state.timeoutWork?.cancel()
        let http = "HTTP/1.1 \(status)\r\nContent-Type: application/json\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
        connection.send(content: http.data(using: .utf8), completion: .contentProcessed { [weak self] _ in
            self?.untrackConnection(connection)
            connection.cancel()
        })
    }

    nonisolated private func receiveNext(_ connection: NWConnection, state: ConnectionBuffer) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            guard let self, !state.isCompleted else { return }
            if let data, !data.isEmpty {
                state.data.append(data)
            }
            if state.data.count > Self.maxRequestBytes {
                self.sendAndClose(
                    connection,
                    state: state,
                    status: "413 Payload Too Large",
                    body: #"{"jsonrpc":"2.0","error":{"code":-32000,"message":"Request exceeds 256 KB limit"}}"#
                )
                return
            }
            switch Self.evaluateRequestFraming(state.data) {
            case .tooLarge:
                self.sendAndClose(
                    connection,
                    state: state,
                    status: "413 Payload Too Large",
                    body: #"{"jsonrpc":"2.0","error":{"code":-32000,"message":"Content-Length exceeds 256 KB limit"}}"#
                )
                return
            case .complete:
                break
            case .incomplete:
                if isComplete && !state.data.isEmpty {
                    break
                }
                if isComplete || error != nil {
                    state.isCompleted = true
                    state.timeoutWork?.cancel()
                    self.untrackConnection(connection)
                    connection.cancel()
                } else {
                    self.receiveNext(connection, state: state)
                }
                return
            }
            guard let rawRequest = String(data: state.data, encoding: .utf8) else {
                state.isCompleted = true
                state.timeoutWork?.cancel()
                self.untrackConnection(connection)
                connection.cancel()
                return
            }
            state.isCompleted = true
            state.timeoutWork?.cancel()
            Task { @MainActor in
                let responseBody = self.handleRawHTTPRequest(rawRequest)
                self.sendAndClose(connection, state: state, status: responseBody.status, body: responseBody.body)
            }
        }
    }

    private enum FramingState: Sendable {
        case incomplete
        case complete
        case tooLarge
    }

    private nonisolated static func evaluateRequestFraming(_ data: Data) -> FramingState {
        guard let sepRange = data.range(of: headerTerminator) else { return .incomplete }
        let headerData = data[..<sepRange.lowerBound]
        guard let headerText = String(data: headerData, encoding: .utf8) else { return .complete }
        var contentLength = 0
        for line in headerText.components(separatedBy: "\r\n") {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let name = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            if name == "content-length" {
                let rawVal = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                if let parsed = Int(rawVal), parsed >= 0 {
                    if parsed > maxRequestBytes { return .tooLarge }
                    contentLength = parsed
                }
            }
        }
        let bodyBytes = data.count - sepRange.upperBound
        return bodyBytes >= contentLength ? .complete : .incomplete
    }

    /// Processes an incoming HTTP JSON-RPC 2.0 MCP request; exposed for deterministic unit tests.
    public func handleRawHTTPRequest(_ raw: String) -> (status: String, body: String) {
        let parts = raw.components(separatedBy: "\r\n\r\n")
        let headerBlock = parts.first ?? ""
        let bodyText = parts.count > 1 ? parts.dropFirst().joined(separator: "\r\n\r\n") : ""

        var hasValidAuth = false
        for line in headerBlock.components(separatedBy: "\r\n") {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let name = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)

            if name == "origin", !value.isEmpty {
                return ("403 Forbidden", #"{"jsonrpc":"2.0","error":{"code":-32003,"message":"Browser origin forbidden"}}"#)
            }
            if name == "host", !Self.isAllowedHostHeader(value) {
                return ("403 Forbidden", #"{"jsonrpc":"2.0","error":{"code":-32003,"message":"Invalid Host header"}}"#)
            }
            if name == "authorization",
               value.count >= 7,
               value.prefix(7).lowercased() == "bearer " {
                let candidate = String(value.dropFirst(7)).trimmingCharacters(in: .whitespaces)
                if Self.constantTimeEqual(candidate, bearerToken) {
                    hasValidAuth = true
                }
            }
        }

        guard hasValidAuth else {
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

    private static func isAllowedHostHeader(_ rawValue: String) -> Bool {
        let trimmed = rawValue.trimmingCharacters(in: .whitespaces).lowercased()
        let hostOnly: String
        if trimmed.hasPrefix("[") {
            guard let closeIdx = trimmed.firstIndex(of: "]") else { return false }
            let after = trimmed.index(after: closeIdx)
            if after < trimmed.endIndex && trimmed[after] != ":" { return false }
            hostOnly = String(trimmed[...closeIdx])
        } else if let colon = trimmed.firstIndex(of: ":") {
            hostOnly = String(trimmed[..<colon])
        } else {
            hostOnly = trimmed
        }
        return hostOnly == "127.0.0.1" || hostOnly == "localhost" || hostOnly == "[::1]"
    }

    private static func constantTimeEqual(_ lhs: String, _ rhs: String) -> Bool {
        let a = Array(lhs.utf8)
        let b = Array(rhs.utf8)
        guard a.count == b.count else { return false }
        var diff: UInt8 = 0
        for idx in 0..<a.count {
            diff |= a[idx] ^ b[idx]
        }
        return diff == 0
    }

    public static func generateToken() -> String {
        var rng = SystemRandomNumberGenerator()
        let hex = (0..<24).map { _ in String(format: "%02x", UInt8.random(in: 0...255, using: &rng)) }.joined()
        return "nt_live_\(hex)"
    }
}
