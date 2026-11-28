import Foundation

enum TraceLog {
    static let logURL = URL(fileURLWithPath: "/tmp/notchplayer-trace.log")

    static func write(_ category: String, _ message: String) {
        let line = "[\(ISO8601DateFormatter().string(from: .now))] [\(category)] \(message)\n"
        print(line, terminator: "")
        guard let data = line.data(using: .utf8) else { return }
        if FileManager.default.fileExists(atPath: logURL.path),
           let handle = try? FileHandle(forWritingTo: logURL) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
            try? handle.close()
        } else {
            try? data.write(to: logURL)
        }
    }
}
