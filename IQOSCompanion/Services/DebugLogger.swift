import Foundation
import Observation

struct LogEntry: Identifiable, Sendable {
    enum Level: String, Sendable {
        case info = "INFO"
        case tx = "TX"
        case rx = "RX"
        case warn = "WARN"
        case error = "ERR"
    }

    let id = UUID()
    let timestamp: Date
    let level: Level
    let message: String
}

@MainActor
@Observable
final class DebugLogger {
    private(set) var entries: [LogEntry] = []
    private let maxEntries = 300

    func log(_ level: LogEntry.Level, _ message: String) {
        entries.append(LogEntry(timestamp: Date(), level: level, message: message))
        if entries.count > maxEntries {
            entries.removeFirst(entries.count - maxEntries)
        }
    }

    func logHex(_ level: LogEntry.Level, prefix: String, bytes: [UInt8]) {
        let hex = bytes.map { String(format: "%02X", $0) }.joined(separator: " ")
        log(level, "\(prefix): \(hex)")
    }

    func clear() {
        entries.removeAll()
    }

    func exportText() -> String {
        let formatter = ISO8601DateFormatter()
        return entries.map { entry in
            "[\(formatter.string(from: entry.timestamp))] [\(entry.level.rawValue)] \(entry.message)"
        }.joined(separator: "\n")
    }
}
