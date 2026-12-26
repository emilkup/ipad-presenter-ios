import SwiftUI

struct StatusBar: View {
    @EnvironmentObject private var externalDisplayManager: ExternalDisplayManager
    @StateObject private var logger = Logger.shared

    @State private var showingLogs = false

    var body: some View {
        HStack(spacing: 12) {
            // External display status
            if externalDisplayManager.isExternalDisplayConnected {
                StatusIndicator(
                    icon: "tv",
                    text: "External Display",
                    color: .green,
                    isActive: true
                )
            }

            // Error indicator
            if logger.recentLogs.contains(where: { $0.level == .error || $0.level == .critical }) {
                Button(action: {
                    showingLogs = true
                }) {
                    StatusIndicator(
                        icon: "exclamationmark.triangle.fill",
                        text: "Issues Detected",
                        color: .red,
                        isActive: true
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer()

            // Debug log viewer (only in debug builds)
            #if DEBUG
            Button(action: {
                showingLogs = true
            }) {
                StatusIndicator(
                    icon: "list.bullet.rectangle",
                    text: "Logs (\(logger.recentLogs.count))",
                    color: .secondary,
                    isActive: false
                )
            }
            .buttonStyle(.plain)
            #endif
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .sheet(isPresented: $showingLogs) {
            LogViewerSheet()
        }
    }
}

struct StatusIndicator: View {
    let icon: String
    let text: String
    let color: Color
    let isActive: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(color)

            Text(text)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(isActive ? color : .secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            isActive ? color.opacity(0.15) : Color.clear
        )
        .cornerRadius(6)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(isActive ? color.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
}

struct LogViewerSheet: View {
    @StateObject private var logger = Logger.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                ForEach(logger.recentLogs.reversed()) { log in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(log.level.emoji)
                            Text(log.category)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(log.timestamp, style: .time)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Text(log.message)
                            .font(.body)

                        Text("\(log.file):\(log.line) in \(log.function)")
                            .font(.caption2)
                            .foregroundColor(Color.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
            .navigationTitle("System Logs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: {
                            logger.clearLogs()
                        }) {
                            Label("Clear Logs", systemImage: "trash")
                        }

                        Button(action: {
                            let logs = logger.exportLogs()
                            UIPasteboard.general.string = logs
                        }) {
                            Label("Copy to Clipboard", systemImage: "doc.on.clipboard")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }
}

#Preview {
    StatusBar()
        .environmentObject(ExternalDisplayManager(presentationState: PresentationState()))
}
