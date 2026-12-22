import Darwin
import Foundation
import IOKit
import os

/// Production macOS telemetry sampler running off MainActor (Mach, sysctl, BSD ifaddrs, IOKit, read-only SMC).
public final class MacSystemTelemetryProvider: TelemetrySnapshotProvider, @unchecked Sendable {
    private struct CPUTicks: Sendable {
        var user: UInt64 = 0
        var system: UInt64 = 0
        var idle: UInt64 = 0
        var nice: UInt64 = 0
    }

    struct ByteSample: Sendable {
        var first: UInt64
        var second: UInt64
        var at: CFAbsoluteTime
    }

    struct NetRates: Sendable {
        var rxRate: Double
        var txRate: Double
        var sessionRx: Double
        var sessionTx: Double
    }

    private struct Counters: Sendable {
        var prevCPU = CPUTicks()
        var prevNet: ByteSample?
        var sessionRx: Double = 0
        var sessionTx: Double = 0
        var prevDisk: ByteSample?
        var topProcesses: [SystemTelemetrySnapshot.TopProcess] = []
    }

    private nonisolated let counters = OSAllocatedUnfairLock(initialState: Counters())

    public init() {}

    public nonisolated func captureSnapshot(refreshProcesses: Bool) async -> SystemTelemetrySnapshot {
        await Task.detached(priority: .utility) { [self] in
            let now = CFAbsoluteTimeGetCurrent()
            let cpu = self.sampleCPU()
            let memory = self.sampleMemory()
            let network = self.sampleNetwork(now: now)
            let disk = self.sampleDisk(now: now)
            let power = SystemTelemetryIO.samplePower()
            let smc = AppleSMCReader.read()
            let thermal = SystemTelemetrySnapshot.Thermal(
                state: SystemTelemetryIO.thermalStateLabel(ProcessInfo.processInfo.thermalState),
                tempC: smc.tempC
            )
            var top = self.counters.withLock { $0.topProcesses }
            if refreshProcesses || top.isEmpty {
                top = SystemTelemetryIO.sampleTopProcesses()
                let sampled = top
                self.counters.withLock { $0.topProcesses = sampled }
            }
            return SystemTelemetrySnapshot(
                cpu: cpu,
                memory: memory,
                network: network,
                disk: disk,
                power: power,
                thermal: thermal,
                fans: smc.fans,
                topProcesses: top
            )
        }.value
    }

    private nonisolated func sampleCPU() -> SystemTelemetrySnapshot.CPU {
        let strideCount = MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride
        var count = mach_msg_type_number_t(strideCount)
        var info = host_cpu_load_info()
        let kr = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, intPtr, &count)
            }
        }
        var totalPct = 0.0
        var userPct = 0.0
        var sysPct = 0.0
        if kr == KERN_SUCCESS {
            let cur = CPUTicks(
                user: UInt64(info.cpu_ticks.0),
                system: UInt64(info.cpu_ticks.1),
                idle: UInt64(info.cpu_ticks.2),
                nice: UInt64(info.cpu_ticks.3)
            )
            let prev = counters.withLock { state -> CPUTicks in
                let old = state.prevCPU
                state.prevCPU = cur
                return old
            }
            let du = cur.user >= prev.user ? cur.user - prev.user : 0
            let ds = cur.system >= prev.system ? cur.system - prev.system : 0
            let di = cur.idle >= prev.idle ? cur.idle - prev.idle : 0
            let dn = cur.nice >= prev.nice ? cur.nice - prev.nice : 0
            let sum = Double(du + ds + di + dn)
            if sum > 0 && (prev.user + prev.system + prev.idle) > 0 {
                userPct = SystemTelemetryIO.round1(Double(du + dn) / sum * 100)
                sysPct = SystemTelemetryIO.round1(Double(ds) / sum * 100)
                totalPct = min(100, SystemTelemetryIO.round1(userPct + sysPct))
            }
        }
        let gpu = SystemTelemetryIO.sampleGPUUtilization()
        let cores = ProcessInfo.processInfo.processorCount
        return .init(totalPercent: totalPct, userPercent: userPct, systemPercent: sysPct, gpuPercent: gpu, cores: cores)
    }

    private nonisolated func sampleMemory() -> SystemTelemetrySnapshot.Memory {
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let totalGB = SystemTelemetryIO.round1(totalBytes / 1_073_741_824)
        var vmStats = vm_statistics64()
        let strideCount = MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        var count = mach_msg_type_number_t(strideCount)
        let kr = withUnsafeMutablePointer(to: &vmStats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }
        var usedGB = 0.0
        var pct = 0.0
        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        if kr == KERN_SUCCESS, pageSize > 0 {
            let page = Double(pageSize)
            let active = Double(vmStats.active_count) * page
            let wired = Double(vmStats.wire_count) * page
            let compressed = Double(vmStats.compressor_page_count) * page
            let usedBytes = active + wired + compressed
            usedGB = SystemTelemetryIO.round1(usedBytes / 1_073_741_824)
            pct = totalBytes > 0 ? min(100, SystemTelemetryIO.round1(usedBytes / totalBytes * 100)) : 0
        }
        let swapGB = SystemTelemetryIO.sampleSwapGB()
        let pressure = pct >= 88 || swapGB >= 4.0 ? "High" : (pct >= 72 || swapGB >= 1.5 ? "Elevated" : "Normal")
        return SystemTelemetrySnapshot.Memory(usedGB: usedGB, totalGB: totalGB, percent: pct, swapGB: swapGB, pressure: pressure)
    }

    private nonisolated func sampleNetwork(now: CFAbsoluteTime) -> SystemTelemetrySnapshot.Network {
        let raw = SystemTelemetryIO.readNetworkCounters()
        let rates = counters.withLock { state -> NetRates in
            let prev = state.prevNet
            state.prevNet = ByteSample(first: raw.rx, second: raw.tx, at: now)
            var rxR = 0.0
            var txR = 0.0
            if let prev, now > prev.at {
                let dt = now - prev.at
                let drx = raw.rx >= prev.first ? Double(raw.rx - prev.first) : 0
                let dtx = raw.tx >= prev.second ? Double(raw.tx - prev.second) : 0
                rxR = (drx / dt).rounded()
                txR = (dtx / dt).rounded()
                state.sessionRx += drx
                state.sessionTx += dtx
            }
            return NetRates(rxRate: rxR, txRate: txR, sessionRx: state.sessionRx, sessionTx: state.sessionTx)
        }
        return SystemTelemetrySnapshot.Network(
            iface: raw.ip == nil ? "Offline" : raw.iface,
            ip: raw.ip,
            rxBytesPerSec: rates.rxRate,
            txBytesPerSec: rates.txRate,
            sessionRxBytes: rates.sessionRx,
            sessionTxBytes: rates.sessionTx
        )
    }

    private nonisolated func sampleDisk(now: CFAbsoluteTime) -> SystemTelemetrySnapshot.Disk {
        let cap = SystemTelemetryIO.readDiskCapacity()
        let rawIO = SystemTelemetryIO.readDiskIOCounters()
        let prev = counters.withLock { state -> ByteSample? in
            let old = state.prevDisk
            state.prevDisk = ByteSample(first: rawIO.read, second: rawIO.write, at: now)
            return old
        }
        var readBps = 0.0
        var writeBps = 0.0
        if let prev, now > prev.at {
            let dt = now - prev.at
            readBps = rawIO.read >= prev.first ? (Double(rawIO.read - prev.first) / dt).rounded() : 0
            writeBps = rawIO.write >= prev.second ? (Double(rawIO.write - prev.second) / dt).rounded() : 0
        }
        return SystemTelemetrySnapshot.Disk(
            freeGB: cap.freeGB,
            totalGB: cap.totalGB,
            usedPercent: cap.usedPct,
            readBytesPerSec: readBps,
            writeBytesPerSec: writeBps
        )
    }
}
