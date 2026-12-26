import Foundation
import SwiftUI

// MARK: - Logger Service
@MainActor
class Logger: ObservableObject {
    static let shared = Logger()

    @Published var recentLogs: [LogEntry] = []
    private let maxLogEntries = 100

    enum LogLevel: String, CaseIterable {
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARNING"
        case error = "ERROR"
        case critical = "CRITICAL"

        var emoji: String {
            switch self {
            case .debug: return "🔍"
            case .info: return "ℹ️"
            case .warning: return "⚠️"
            case .error: return "❌"
            case .critical: return "🚨"
            }
        }

        var color: Color {
            switch self {
            case .debug: return .gray
            case .info: return .blue
            case .warning: return .orange
            case .error: return .red
            case .critical: return .purple
            }
        }
    }

    struct LogEntry: Identifiable {
        let id = UUID()
        let timestamp: Date
        let level: LogLevel
        let message: String
        let category: String
        let file: String
        let function: String
        let line: Int
    }

    private init() {}

    func log(
        _ message: String,
        level: LogLevel,
        category: String,
        file: String = #file,
        function: String = #function,
        line: Int = #line
    ) {
        let entry = LogEntry(
            timestamp: Date(),
            level: level,
            message: message,
            category: category,
            file: URL(fileURLWithPath: file).lastPathComponent,
            function: function,
            line: line
        )

        recentLogs.append(entry)

        // Keep only recent logs
        if recentLogs.count > maxLogEntries {
            recentLogs.removeFirst(recentLogs.count - maxLogEntries)
        }

        // Print to console in debug builds
        #if DEBUG
        let timestamp = DateFormatter.logFormatter.string(from: entry.timestamp)
        print("[\(timestamp)] \(level.emoji) \(level.rawValue) [\(category)] \(message)")
        #endif
    }

    // Convenience methods
    func debug(_ message: String, category: String = "App", file: String = #file, function: String = #function, line: Int = #line) {
        log(message, level: .debug, category: category, file: file, function: function, line: line)
    }

    func info(_ message: String, category: String = "App", file: String = #file, function: String = #function, line: Int = #line) {
        log(message, level: .info, category: category, file: file, function: function, line: line)
    }

    func warning(_ message: String, category: String = "App", file: String = #file, function: String = #function, line: Int = #line) {
        log(message, level: .warning, category: category, file: file, function: function, line: line)
    }

    func error(_ message: String, category: String = "App", file: String = #file, function: String = #function, line: Int = #line) {
        log(message, level: .error, category: category, file: file, function: function, line: line)
    }

    func critical(_ message: String, category: String = "App", file: String = #file, function: String = #function, line: Int = #line) {
        log(message, level: .critical, category: category, file: file, function: function, line: line)
    }

    func logError(_ error: AppError, category: String = "Error", file: String = #file, function: String = #function, line: Int = #line) {
        // Convert ErrorHandling.LogLevel to Logger.LogLevel
        let logLevel: LogLevel
        switch error.severity {
        case .debug: logLevel = .debug
        case .info: logLevel = .info
        case .warning: logLevel = .warning
        case .error: logLevel = .error
        case .critical: logLevel = .critical
        }

        log(error.localizedDescription, level: logLevel, category: category, file: file, function: function, line: line)
    }

    func clearLogs() {
        recentLogs.removeAll()
    }

    func exportLogs() -> String {
        return recentLogs.map { entry in
            let timestamp = DateFormatter.logFormatter.string(from: entry.timestamp)
            return "[\(timestamp)] \(entry.level.rawValue) [\(entry.category)] \(entry.message) - \(entry.file):\(entry.line) in \(entry.function)"
        }.joined(separator: "\n")
    }
}

// MARK: - DateFormatter Extension
extension DateFormatter {
    static let logFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return formatter
    }()
}
