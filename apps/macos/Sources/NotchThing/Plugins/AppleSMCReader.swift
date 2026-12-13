import Foundation
import IOKit

/// Read-only AppleSMC sensor reader (temperature °C and fan RPM/min/max/mode); never writes SMC keys.
enum AppleSMCReader {
    struct Snapshot: Sendable {
        let tempC: Double?
        let fans: [SystemTelemetrySnapshot.Fan]
    }

    private struct SMCResult {
        let dataType: UInt32
        let dataSize: UInt32
        let bytes: [UInt8]
    }

    private nonisolated static let kSMCHandleYPCEvent: UInt32 = 2
    private nonisolated static let kSMCReadKey: UInt8 = 5
    private nonisolated static let kSMCGetKeyInfo: UInt8 = 9
    private nonisolated static let structSize = 80

    nonisolated static func read() -> Snapshot {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else { return Snapshot(tempC: nil, fans: []) }
        defer { IOObjectRelease(service) }

        var conn: io_connect_t = 0
        guard IOServiceOpen(service, mach_task_self_, 0, &conn) == kIOReturnSuccess else {
            return Snapshot(tempC: nil, fans: [])
        }
        defer { IOServiceClose(conn) }

        let tempC = readPrimaryTemperature(conn: conn)
        let fans = readFans(conn: conn)
        return Snapshot(tempC: tempC, fans: fans)
    }

    private nonisolated static func readPrimaryTemperature(conn: io_connect_t) -> Double? {
        // Apple Silicon & Intel common CPU/SoC die keys in priority order
        let keys = ["Tp01", "Tp05", "Tp09", "TC0P", "TC0D", "TC0E", "TC0F", "Tg05"]
        var readings: [Double] = []
        for key in keys {
            if let val = readNumericKey(conn: conn, key: key), (15.0...120.0).contains(val) {
                readings.append(val)
            }
        }
        guard !readings.isEmpty else { return nil }
        let peak = readings.max() ?? readings[0]
        return (peak * 10).rounded() / 10
    }

    private nonisolated static func readFans(conn: io_connect_t) -> [SystemTelemetrySnapshot.Fan] {
        guard let countVal = readNumericKey(conn: conn, key: "FNum") else { return [] }
        let fanCount = max(0, min(8, Int(countVal.rounded())))
        guard fanCount > 0 else { return [] }

        var result: [SystemTelemetrySnapshot.Fan] = []
        for idx in 0..<fanCount {
            let rpm = Int((readNumericKey(conn: conn, key: "F\(idx)Ac") ?? 0).rounded())
            let minRPM = Int((readNumericKey(conn: conn, key: "F\(idx)Mn") ?? 1200).rounded())
            let maxRPM = Int((readNumericKey(conn: conn, key: "F\(idx)Mx") ?? 5800).rounded())
            let modeVal = Int((readNumericKey(conn: conn, key: "F\(idx)Md") ?? 0).rounded())
            let label = fanLabel(index: idx, total: fanCount)
            result.append(
                SystemTelemetrySnapshot.Fan(
                    index: idx,
                    name: label,
                    rpm: max(0, rpm),
                    minRPM: max(0, minRPM),
                    maxRPM: max(minRPM, maxRPM),
                    mode: modeVal == 1 ? "manual" : "auto"
                )
            )
        }
        return result
    }

    private nonisolated static func fanLabel(index: Int, total: Int) -> String {
        if total == 1 { return "System Fan" }
        if total == 2 { return index == 0 ? "Left Fan" : "Right Fan" }
        return "Fan \(index + 1)"
    }

    private nonisolated static func readNumericKey(conn: io_connect_t, key: String) -> Double? {
        guard let raw = readKey(conn: conn, key: key) else { return nil }
        return decodeSMCValue(raw)
    }

    private nonisolated static func readKey(conn: io_connect_t, key: String) -> SMCResult? {
        guard let keyCode = fourCC(key) else { return nil }
        var infoIn = [UInt8](repeating: 0, count: structSize)
        writeUInt32(keyCode, to: &infoIn, offset: 0)
        infoIn[42] = kSMCGetKeyInfo
        guard let infoOut = callSMC(conn: conn, input: infoIn) else { return nil }

        let dataSize = readUInt32(from: infoOut, offset: 28)
        let dataType = readUInt32(from: infoOut, offset: 32)
        guard dataSize > 0, dataSize <= 32 else { return nil }

        var readIn = [UInt8](repeating: 0, count: structSize)
        writeUInt32(keyCode, to: &readIn, offset: 0)
        writeUInt32(dataSize, to: &readIn, offset: 28)
        readIn[42] = kSMCReadKey
        guard let readOut = callSMC(conn: conn, input: readIn) else { return nil }

        let bytes = Array(readOut[48..<48 + Int(dataSize)])
        return SMCResult(dataType: dataType, dataSize: dataSize, bytes: bytes)
    }

    private nonisolated static func callSMC(conn: io_connect_t, input: [UInt8]) -> [UInt8]? {
        var inBuf = input
        var outBuf = [UInt8](repeating: 0, count: structSize)
        var outSize = structSize
        let kr = inBuf.withUnsafeMutableBytes { inPtr in
            outBuf.withUnsafeMutableBytes { outPtr in
                IOConnectCallStructMethod(
                    conn,
                    kSMCHandleYPCEvent,
                    inPtr.baseAddress,
                    structSize,
                    outPtr.baseAddress,
                    &outSize
                )
            }
        }
        guard kr == kIOReturnSuccess, outBuf[40] == 0 else { return nil }
        return outBuf
    }

    private nonisolated static func decodeSMCValue(_ res: SMCResult) -> Double? {
        let typeStr = fourCCString(res.dataType)
        let b = res.bytes
        if typeStr == "flt ", b.count >= 4 {
            let bits = UInt32(b[0]) | (UInt32(b[1]) << 8) | (UInt32(b[2]) << 16) | (UInt32(b[3]) << 24)
            let f = Float(bitPattern: bits)
            return f.isFinite ? Double(f) : nil
        }
        if typeStr == "sp78", b.count >= 2 {
            return Double(Int16(bitPattern: (UInt16(b[0]) << 8) | UInt16(b[1]))) / 256.0
        }
        if typeStr == "fpe2", b.count >= 2 {
            return Double((UInt16(b[0]) << 8) | UInt16(b[1])) / 4.0
        }
        return decodeUnsignedSMC(typeStr: typeStr, bytes: b)
    }

    private nonisolated static func decodeUnsignedSMC(typeStr: String, bytes b: [UInt8]) -> Double? {
        switch typeStr {
        case "ui8 ":
            return b.isEmpty ? nil : Double(b[0])
        case "ui16":
            return b.count >= 2 ? Double((UInt16(b[0]) << 8) | UInt16(b[1])) : nil
        case "ui32":
            guard b.count >= 4 else { return nil }
            let val = (UInt32(b[0]) << 24) | (UInt32(b[1]) << 16) | (UInt32(b[2]) << 8) | UInt32(b[3])
            return Double(val)
        default:
            return nil
        }
    }

    private nonisolated static func fourCC(_ s: String) -> UInt32? {
        let bytes = Array(s.utf8)
        guard bytes.count == 4 else { return nil }
        return (UInt32(bytes[0]) << 24) | (UInt32(bytes[1]) << 16) | (UInt32(bytes[2]) << 8) | UInt32(bytes[3])
    }

    private nonisolated static func fourCCString(_ code: UInt32) -> String {
        let bytes: [UInt8] = [
            UInt8((code >> 24) & 0xFF),
            UInt8((code >> 16) & 0xFF),
            UInt8((code >> 8) & 0xFF),
            UInt8(code & 0xFF)
        ]
        return String(bytes: bytes, encoding: .ascii) ?? ""
    }

    private nonisolated static func writeUInt32(_ value: UInt32, to buf: inout [UInt8], offset: Int) {
        buf[offset] = UInt8(value & 0xFF)
        buf[offset + 1] = UInt8((value >> 8) & 0xFF)
        buf[offset + 2] = UInt8((value >> 16) & 0xFF)
        buf[offset + 3] = UInt8((value >> 24) & 0xFF)
    }

    private nonisolated static func readUInt32(from buf: [UInt8], offset: Int) -> UInt32 {
        UInt32(buf[offset])
            | (UInt32(buf[offset + 1]) << 8)
            | (UInt32(buf[offset + 2]) << 16)
            | (UInt32(buf[offset + 3]) << 24)
    }
}
