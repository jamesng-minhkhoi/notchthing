import Darwin
import Foundation
import IOKit
import IOKit.ps

/// Stateless IOKit / BSD / Power / Process helpers for `MacSystemTelemetryProvider`.
enum SystemTelemetryIO {
    struct NetRaw: Sendable {
        let iface: String
        let ip: String?
        let rx: UInt64
        let tx: UInt64
    }

    struct DiskCapacity: Sendable {
        let freeGB: Double
        let totalGB: Double
        let usedPct: Double
    }

    struct DiskRaw: Sendable {
        let read: UInt64
        let write: UInt64
    }

    struct SmartBattery: Sendable {
        let watts: Double?
        let cycles: Int?
        let health: Int?
    }

    nonisolated static func sampleGPUUtilization() -> Double? {
        var iter: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iter) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iter) }
        var service = IOIteratorNext(iter)
        while service != 0 {
            defer { IOObjectRelease(service); service = IOIteratorNext(iter) }
            var propsRef: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(service, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
                  let dict = propsRef?.takeRetainedValue() as? [String: Any],
                  let perf = dict["PerformanceStatistics"] as? [String: Any] else { continue }
            if let util = (perf["Device Utilization %"] as? NSNumber) ?? (perf["GPU Activity(%)"] as? NSNumber) {
                return min(100, max(0, round1(util.doubleValue)))
            }
        }
        return nil
    }

    nonisolated static func sampleSwapGB() -> Double {
        var swap = xsw_usage()
        var size = MemoryLayout<xsw_usage>.stride
        guard sysctlbyname("vm.swapusage", &swap, &size, nil, 0) == 0 else { return 0 }
        return round1(Double(swap.xsu_used) / 1_073_741_824)
    }

    nonisolated static func readNetworkCounters() -> NetRaw {
        var addrs: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&addrs) == 0, let head = addrs else {
            return NetRaw(iface: "Offline", ip: nil, rx: 0, tx: 0)
        }
        defer { freeifaddrs(head) }

        var totalRx: UInt64 = 0
        var totalTx: UInt64 = 0
        var primaryName = "en0"
        var primaryIP: String?
        var cursor: UnsafeMutablePointer<ifaddrs>? = head
        while let node = cursor {
            defer { cursor = node.pointee.ifa_next }
            let flags = Int32(node.pointee.ifa_flags)
            guard (flags & IFF_UP) != 0, (flags & IFF_LOOPBACK) == 0, let addr = node.pointee.ifa_addr else { continue }
            let nameBytes = sequence(first: node.pointee.ifa_name, next: { $0 + 1 })
                .prefix(while: { $0.pointee != 0 })
                .map { UInt8(bitPattern: $0.pointee) }
            let name = String(bytes: nameBytes, encoding: .utf8) ?? ""
            guard name.hasPrefix("en") else { continue }
            if addr.pointee.sa_family == UInt8(AF_LINK), let data = node.pointee.ifa_data?.assumingMemoryBound(to: if_data.self) {
                totalRx &+= UInt64(data.pointee.ifi_ibytes)
                totalTx &+= UInt64(data.pointee.ifi_obytes)
            } else if addr.pointee.sa_family == UInt8(AF_INET), primaryIP == nil {
                var hostBuf = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                let len = socklen_t(addr.pointee.sa_len)
                if getnameinfo(addr, len, &hostBuf, socklen_t(hostBuf.count), nil, 0, NI_NUMERICHOST) == 0 {
                    let ipBytes = hostBuf.prefix(while: { $0 != 0 }).map { UInt8(bitPattern: $0) }
                    primaryName = name
                    primaryIP = String(bytes: ipBytes, encoding: .utf8)
                }
            }
        }
        return NetRaw(iface: primaryName, ip: primaryIP, rx: totalRx, tx: totalTx)
    }

    nonisolated static func readDiskCapacity() -> DiskCapacity {
        let rootURL = URL(fileURLWithPath: "/")
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]
        guard let vals = try? rootURL.resourceValues(forKeys: keys),
              let cap = vals.volumeTotalCapacity else {
            return DiskCapacity(freeGB: 0, totalGB: 0, usedPct: 0)
        }
        let avail = vals.volumeAvailableCapacityForImportantUsage ?? 0
        let totalGB = (Double(cap) / 1_000_000_000).rounded()
        let freeGB = (Double(avail) / 1_000_000_000).rounded()
        let usedPct = totalGB > 0 ? min(100, round1((totalGB - freeGB) / totalGB * 100)) : 0
        return DiskCapacity(freeGB: freeGB, totalGB: totalGB, usedPct: usedPct)
    }

    nonisolated static func readDiskIOCounters() -> DiskRaw {
        var iter: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDriver"), &iter) == KERN_SUCCESS else {
            return DiskRaw(read: 0, write: 0)
        }
        defer { IOObjectRelease(iter) }
        var totalR: UInt64 = 0
        var totalW: UInt64 = 0
        var drv = IOIteratorNext(iter)
        while drv != 0 {
            defer { IOObjectRelease(drv); drv = IOIteratorNext(iter) }
            var propsRef: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(drv, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
                  let dict = propsRef?.takeRetainedValue() as? [String: Any],
                  let stats = dict["Statistics"] as? [String: Any] else { continue }
            if let r = stats["Bytes (Read)"] as? NSNumber { totalR &+= r.uint64Value }
            if let w = stats["Bytes (Write)"] as? NSNumber { totalW &+= w.uint64Value }
        }
        return DiskRaw(read: totalR, write: totalW)
    }

    nonisolated static func samplePower() -> SystemTelemetrySnapshot.Power {
        var battPct: Int?
        var charging = false
        if let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
           let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] {
            for ps in list {
                guard let desc = IOPSGetPowerSourceDescription(info, ps)?.takeUnretainedValue() as? [String: Any] else { continue }
                if let cur = desc[kIOPSCurrentCapacityKey] as? Int, let maxCap = desc[kIOPSMaxCapacityKey] as? Int, maxCap > 0 {
                    battPct = min(100, max(0, Int((Double(cur) / Double(maxCap) * 100).rounded())))
                }
                let isAC = (desc[kIOPSPowerSourceStateKey] as? String) == kIOPSACPowerValue
                charging = (desc[kIOPSIsChargingKey] as? Bool) ?? isAC
            }
        }
        let smart = readSmartBattery()
        return SystemTelemetrySnapshot.Power(
            batteryPercent: battPct,
            isCharging: charging,
            watts: smart.watts,
            cycleCount: smart.cycles,
            healthPercent: smart.health
        )
    }

    private nonisolated static func readSmartBattery() -> SmartBattery {
        let svc = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard svc != 0 else { return SmartBattery(watts: nil, cycles: nil, health: nil) }
        defer { IOObjectRelease(svc) }
        var propsRef: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(svc, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = propsRef?.takeRetainedValue() as? [String: Any] else {
            return SmartBattery(watts: nil, cycles: nil, health: nil)
        }
        let cycles = dict["CycleCount"] as? Int
        var health: Int?
        if let rawMax = dict["AppleRawMaxCapacity"] as? Double, let design = dict["DesignCapacity"] as? Double, design > 0 {
            health = min(100, max(1, Int((rawMax / design * 100).rounded())))
        }
        var watts: Double?
        if let mv = dict["Voltage"] as? Double, let ma = dict["InstantAmperage"] as? Int64 {
            let computed = round1(abs(mv * Double(ma)) / 1_000_000.0)
            if (0...250).contains(computed) { watts = computed }
        }
        return SmartBattery(watts: watts, cycles: cycles, health: health)
    }

    nonisolated static func sampleTopProcesses() -> [SystemTelemetrySnapshot.TopProcess] {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/ps")
        proc.arguments = ["-axo", "pid=,pcpu=,rss=,comm="]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = Pipe()
        guard (try? proc.run()) != nil else { return nativeTopProcesses() } // `ps` can't run in the App Store edition.
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        proc.waitUntilExit()
        guard let output = String(bytes: data, encoding: .utf8) else { return [] }

        var list: [SystemTelemetrySnapshot.TopProcess] = []
        for raw in output.split(separator: "\n") {
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            let parts = trimmed.split(maxSplits: 3, omittingEmptySubsequences: true, whereSeparator: { $0.isWhitespace })
            guard parts.count == 4,
                  let pid = Int32(parts[0]),
                  let cpu = Double(parts[1].replacingOccurrences(of: ",", with: ".")),
                  let rssKB = Double(parts[2]) else { continue }
            let name = URL(fileURLWithPath: String(parts[3])).lastPathComponent
            guard !name.isEmpty else { continue }
            list.append(SystemTelemetrySnapshot.TopProcess(pid: pid, name: name, cpu: round1(cpu), memoryMB: (rssKB / 1024.0).rounded()))
        }
        return Array(list.sorted { $0.cpu > $1.cpu }.prefix(3))
    }

    private nonisolated static func nativeTopProcesses() -> [SystemTelemetrySnapshot.TopProcess] {
        NativeProcessTable.entries().map { entry in
            SystemTelemetrySnapshot.TopProcess(
                pid: entry.pid, name: URL(fileURLWithPath: entry.executable).lastPathComponent,
                cpu: NativeProcessTable.cpu(of: entry.pid), memoryMB: (Double(NativeProcessTable.memoryBytes(of: entry.pid)) / 1_048_576).rounded()
            )
        }
        .sorted { $0.cpu > $1.cpu }.prefix(3).map { $0 }
    }

    nonisolated static func thermalStateLabel(_ state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal: return "Nominal"
        case .fair: return "Warm"
        case .serious: return "High"
        case .critical: return "Critical"
        @unknown default: return "Nominal"
        }
    }

    nonisolated static func round1(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }
}
