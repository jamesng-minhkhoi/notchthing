import Foundation

/// Normalized macOS system telemetry snapshot delivered to plugins with `telemetry` permission.
public struct SystemTelemetrySnapshot: Codable, Equatable, Sendable {
    public struct CPU: Codable, Equatable, Sendable {
        public let totalPercent: Double
        public let userPercent: Double
        public let systemPercent: Double
        public let gpuPercent: Double?
        public let cores: Int

        public nonisolated init(
            totalPercent: Double,
            userPercent: Double,
            systemPercent: Double,
            gpuPercent: Double? = nil,
            cores: Int
        ) {
            self.totalPercent = totalPercent
            self.userPercent = userPercent
            self.systemPercent = systemPercent
            self.gpuPercent = gpuPercent
            self.cores = cores
        }
    }

    public struct Memory: Codable, Equatable, Sendable {
        public let usedGB: Double
        public let totalGB: Double
        public let percent: Double
        public let swapGB: Double
        public let pressure: String

        public nonisolated init(
            usedGB: Double,
            totalGB: Double,
            percent: Double,
            swapGB: Double,
            pressure: String
        ) {
            self.usedGB = usedGB
            self.totalGB = totalGB
            self.percent = percent
            self.swapGB = swapGB
            self.pressure = pressure
        }
    }

    public struct Network: Codable, Equatable, Sendable {
        public let iface: String
        public let ip: String?
        public let rxBytesPerSec: Double
        public let txBytesPerSec: Double
        public let sessionRxBytes: Double
        public let sessionTxBytes: Double

        public nonisolated init(
            iface: String,
            ip: String? = nil,
            rxBytesPerSec: Double,
            txBytesPerSec: Double,
            sessionRxBytes: Double,
            sessionTxBytes: Double
        ) {
            self.iface = iface
            self.ip = ip
            self.rxBytesPerSec = rxBytesPerSec
            self.txBytesPerSec = txBytesPerSec
            self.sessionRxBytes = sessionRxBytes
            self.sessionTxBytes = sessionTxBytes
        }
    }

    public struct Disk: Codable, Equatable, Sendable {
        public let freeGB: Double
        public let totalGB: Double
        public let usedPercent: Double
        public let readBytesPerSec: Double
        public let writeBytesPerSec: Double

        public nonisolated init(
            freeGB: Double,
            totalGB: Double,
            usedPercent: Double,
            readBytesPerSec: Double,
            writeBytesPerSec: Double
        ) {
            self.freeGB = freeGB
            self.totalGB = totalGB
            self.usedPercent = usedPercent
            self.readBytesPerSec = readBytesPerSec
            self.writeBytesPerSec = writeBytesPerSec
        }
    }

    public struct Power: Codable, Equatable, Sendable {
        public let batteryPercent: Int?
        public let isCharging: Bool
        public let watts: Double?
        public let cycleCount: Int?
        public let healthPercent: Int?

        public nonisolated init(
            batteryPercent: Int? = nil,
            isCharging: Bool,
            watts: Double? = nil,
            cycleCount: Int? = nil,
            healthPercent: Int? = nil
        ) {
            self.batteryPercent = batteryPercent
            self.isCharging = isCharging
            self.watts = watts
            self.cycleCount = cycleCount
            self.healthPercent = healthPercent
        }
    }

    public struct Thermal: Codable, Equatable, Sendable {
        public let state: String
        public let tempC: Double?

        public nonisolated init(state: String, tempC: Double? = nil) {
            self.state = state
            self.tempC = tempC
        }
    }

    public struct Fan: Codable, Equatable, Sendable {
        public let index: Int
        public let name: String
        public let rpm: Int
        public let minRPM: Int
        public let maxRPM: Int
        public let mode: String

        public nonisolated init(index: Int, name: String, rpm: Int, minRPM: Int, maxRPM: Int, mode: String) {
            self.index = index
            self.name = name
            self.rpm = rpm
            self.minRPM = minRPM
            self.maxRPM = maxRPM
            self.mode = mode
        }
    }

    public struct TopProcess: Codable, Equatable, Sendable {
        public let pid: Int32
        public let name: String
        public let cpu: Double
        public let memoryMB: Double

        public nonisolated init(pid: Int32, name: String, cpu: Double, memoryMB: Double) {
            self.pid = pid
            self.name = name
            self.cpu = cpu
            self.memoryMB = memoryMB
        }
    }

    public let cpu: CPU
    public let memory: Memory
    public let network: Network
    public let disk: Disk
    public let power: Power
    public let thermal: Thermal
    public let fans: [Fan]
    public let topProcesses: [TopProcess]

    public nonisolated init(
        cpu: CPU,
        memory: Memory,
        network: Network,
        disk: Disk,
        power: Power,
        thermal: Thermal,
        fans: [Fan],
        topProcesses: [TopProcess]
    ) {
        self.cpu = cpu
        self.memory = memory
        self.network = network
        self.disk = disk
        self.power = power
        self.thermal = thermal
        self.fans = fans
        self.topProcesses = topProcesses
    }
}

/// Dependency-Inverted telemetry provider contract (live Mach/IOKit vs deterministic test mock).
public protocol TelemetrySnapshotProvider: Sendable {
    /// `refreshProcesses: false` keeps the last process list instead of launching `ps`.
    func captureSnapshot(refreshProcesses: Bool) async -> SystemTelemetrySnapshot
}

/// Deterministic mock telemetry provider for Swift unit tests.
public struct MockTelemetrySnapshotProvider: TelemetrySnapshotProvider {
    private let fixture: SystemTelemetrySnapshot

    public init(fixture: SystemTelemetrySnapshot) {
        self.fixture = fixture
    }

    public nonisolated func captureSnapshot(refreshProcesses: Bool) async -> SystemTelemetrySnapshot {
        fixture
    }
}
