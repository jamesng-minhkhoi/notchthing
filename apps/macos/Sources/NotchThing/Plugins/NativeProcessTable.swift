import Darwin
import Foundation

/// Reads the process table straight from the kernel. `ps` and `lsof` don't run in the App Store edition.
nonisolated enum NativeProcessTable {
    struct Entry {
        let pid: Int32
        /// Arguments joined by spaces, as `ps -o args` prints them.
        let command: String
        let executable: String
    }

    /// Every process whose arguments this user may read.
    static func entries() -> [Entry] {
        pids().compactMap { pid in
            guard let arguments = arguments(of: pid) else { return nil }
            return Entry(pid: pid, command: arguments.list.joined(separator: " "), executable: arguments.executable)
        }
    }

    private static func pids() -> [Int32] {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0 else { return [] }
        let stride = MemoryLayout<kinfo_proc>.stride
        var table = [kinfo_proc](repeating: kinfo_proc(), count: size / stride + 32) // Room for processes started meanwhile.
        size = table.count * stride
        guard sysctl(&mib, 3, &table, &size, nil, 0) == 0 else { return [] }
        return table.prefix(size / stride).map(\.kp_proc.p_pid).filter { $0 > 0 }
    }

    /// Stops after the last argument: the environment follows it, and can hold secrets.
    static func arguments(of pid: Int32) -> (executable: String, list: [String])? {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 4 else { return nil }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0, size > 4 else { return nil }
        return parse(buffer.prefix(size))
    }

    static func parse(_ buffer: ArraySlice<UInt8>) -> (executable: String, list: [String])? {
        guard buffer.count > 4 else { return nil }
        let count = buffer.prefix(4).enumerated().reduce(0) { $0 | Int($1.element) << (8 * $1.offset) }
        var rest = buffer.dropFirst(4)
        let executable = String(decoding: rest.prefix { $0 != 0 }, as: UTF8.self)
        rest = rest.drop { $0 != 0 }.drop { $0 == 0 }
        var list: [String] = []
        while list.count < count, !rest.isEmpty {
            list.append(String(decoding: rest.prefix { $0 != 0 }, as: UTF8.self))
            rest = rest.drop { $0 != 0 }.dropFirst()
        }
        return list.isEmpty ? nil : (executable, list)
    }

    /// Percent of one core, added up over the threads: the same recent average `ps` shows.
    static func cpu(of pid: Int32) -> Double {
        var task = proc_taskinfo()
        let taskSize = Int32(MemoryLayout<proc_taskinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &task, taskSize) == taskSize, task.pti_threadnum > 0 else { return 0 }
        var handles = [UInt64](repeating: 0, count: Int(task.pti_threadnum) + 8)
        let bytes = proc_pidinfo(pid, PROC_PIDLISTTHREADS, 0, &handles, Int32(handles.count * MemoryLayout<UInt64>.size))
        guard bytes > 0 else { return 0 }
        let total = handles.prefix(Int(bytes) / MemoryLayout<UInt64>.size).reduce(0) { sum, handle in
            var thread = proc_threadinfo()
            let size = Int32(MemoryLayout<proc_threadinfo>.size)
            guard proc_pidinfo(pid, PROC_PIDTHREADINFO, handle, &thread, size) == size else { return sum }
            return sum + Int(thread.pth_cpu_usage)
        }
        return (Double(total) / Double(TH_USAGE_SCALE) * 1000).rounded() / 10
    }

    static func memoryBytes(of pid: Int32) -> UInt64 {
        var task = proc_taskinfo()
        let size = Int32(MemoryLayout<proc_taskinfo>.size)
        return proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &task, size) == size ? task.pti_resident_size : 0
    }

    static func workingDirectory(of pid: Int32) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        let path = withUnsafeBytes(of: info.pvi_cdir.vip_path) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return path.isEmpty ? nil : path
    }
}
