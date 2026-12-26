import Foundation
import SwiftUI
import os.log

// MARK: - Error Types

enum AppError: LocalizedError, Equatable {
    case fileAccess(String)
    case fileImport(String)
    case slideDecoding(String)
    case persistence(String)
    case externalDisplay(String)
    case network(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .fileAccess(let message):
            return "File Access Error: \(message)"
        case .fileImport(let message):
            return "Import Error: \(message)"
        case .slideDecoding(let message):
            return "Slide Processing Error: \(message)"
        case .persistence(let message):
            return "Storage Error: \(message)"
        case .externalDisplay(let message):
            return "External Display Error: \(message)"
        case .network(let message):
            return "Network Error: \(message)"
        case .unknown(let message):
            return "Unexpected Error: \(message)"
        }
    }

    var userFriendlyMessage: String {
        switch self {
        case .fileAccess:
            return "Unable to access the selected file. Please check file permissions."
        case .fileImport:
            return "Failed to import the presentation. Please ensure the file is a valid HTML document."
        case .slideDecoding:
            return "Unable to process the presentation content. The file may be corrupted or in an unsupported format."
        case .persistence:
            return "Failed to save your presentation. Please check available storage space."
        case .externalDisplay:
            return "External display connection issue. Please check your display connection."
        case .network:
            return "Network connection failed. Please check your internet connection."
        case .unknown:
            return "An unexpected error occurred. Please try again."
        }
    }

    var icon: String {
        switch self {
        case .fileAccess:
            return "folder.badge.questionmark"
        case .fileImport:
            return "doc.badge.exclamationmark"
        case .slideDecoding:
            return "exclamationmark.triangle"
        case .persistence:
            return "externaldrive.badge.exclamationmark"
        case .externalDisplay:
            return "tv.badge.wifi.exclamationmark"
        case .network:
            return "wifi.exclamationmark"
        case .unknown:
            return "questionmark.circle"
        }
    }

    var severity: LogLevel {
        switch self {
        case .fileAccess, .fileImport, .slideDecoding:
            return .warning
        case .persistence, .externalDisplay:
            return .error
        case .network:
            return .info
        case .unknown:
            return .error
        }
    }
}

// MARK: - Logging System

enum LogLevel: String, CaseIterable {
    case debug = "DEBUG"
    case info = "INFO"
    case warning = "WARNING"
    case error = "ERROR"
    case critical = "CRITICAL"

    var osLogType: OSLogType {
        switch self {
        case .debug:
            return .debug
        case .info:
            return .info
        case .warning:
            return .default
        case .error:
            return .error
        case .critical:
            return .fault
        }
    }

    var emoji: String {
        switch self {
        case .debug:
            return "🔍"
        case .info:
            return "ℹ️"
        case .warning:
            return "⚠️"
        case .error:
            return "❌"
        case .critical:
            return "🚨"
        }
    }
}



// MARK: - Error Handler

@MainActor
class ErrorHandler: ObservableObject {
    static let shared = ErrorHandler()

    @Published var currentError: AppError?
    @Published var showErrorAlert = false
    @Published var errorHistory: [AppError] = []

    private let logger = Logger.shared
    private let maxErrorHistory = 50

    private init() {}

    func handle(_ error: AppError) {
        logger.logError(error)

        // Add to history
        errorHistory.append(error)
        if errorHistory.count > maxErrorHistory {
            errorHistory.removeFirst()
        }

        // Show alert for user-facing errors
        currentError = error
        showErrorAlert = true
    }

    func handle(_ error: Error, as appError: AppError? = nil) {
        let finalError = appError ?? AppError.unknown(error.localizedDescription)
        handle(finalError)
    }

    func clearCurrentError() {
        currentError = nil
        showErrorAlert = false
    }

    func clearErrorHistory() {
        errorHistory.removeAll()
    }
}

// MARK: - Result Extensions

extension Result {
    @MainActor
    func handleError(with handler: ErrorHandler? = nil, as appError: AppError? = nil) -> Success? {
        switch self {
        case .success(let value):
            return value
        case .failure(let error):
            let finalError = appError ?? AppError.unknown(error.localizedDescription)
            (handler ?? .shared).handle(finalError)
            return nil
        }
    }
}

// MARK: - SwiftUI Extensions

extension View {
    @MainActor
    func errorAlert() -> some View {
        @StateObject var errorHandler = ErrorHandler.shared

        return self.alert(
            "Error",
            isPresented: $errorHandler.showErrorAlert,
            presenting: errorHandler.currentError
        ) { error in
            Button("OK") {
                errorHandler.clearCurrentError()
            }
            Button("View Logs") {
                // This could open a log viewer
                Logger.shared.info("User requested to view logs", category: "UI")
            }
        } message: { error in
            VStack(alignment: .leading, spacing: 8) {
                Label(error.userFriendlyMessage, systemImage: error.icon)
                if let description = error.errorDescription {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}
