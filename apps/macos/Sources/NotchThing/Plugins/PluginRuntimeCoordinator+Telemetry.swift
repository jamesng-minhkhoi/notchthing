import Foundation

extension PluginRuntimeCoordinator {
    func startTelemetryMonitorLoop() {
        telemetryMonitorTask?.cancel()
        telemetryMonitorTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                if self.hasAllowedPlugin(.telemetry) {
                    await self.refreshTelemetryNow()
                }
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    @discardableResult
    public func refreshTelemetryNow() async -> Bool {
        guard hasAllowedPlugin(.telemetry) else { return false }
        let snapshot = await telemetryProvider.captureSnapshot(refreshProcesses: isHUDExpanded)
        guard !Task.isCancelled else { return false }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(snapshot),
              let json = String(data: data, encoding: .utf8) else {
            return false
        }
        return host.broadcastSystemEvent(name: "telemetry", payloadJSON: json, requiring: .telemetry)
    }
}
