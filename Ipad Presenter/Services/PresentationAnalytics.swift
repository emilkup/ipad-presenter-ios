import SwiftUI
import Foundation
import Combine

class PresentationAnalytics: ObservableObject {
    static let shared = PresentationAnalytics()

    @Published var currentSession: PresentationSession?
    @Published var sessionHistory: [PresentationSession] = []
    @Published var insights: [PresentationInsight] = []
    @Published var isRecording = false

    private var slideTimings: [Int: TimeInterval] = [:]
    private var slideStartTime: Date?
    private var currentSlideIndex = 0

    private init() {
        loadSessionHistory()
    }

    // MARK: - Session Management

    @MainActor
    func startSession(presentationName: String, totalSlides: Int) {
        let session = PresentationSession(
            id: UUID(),
            presentationName: presentationName,
            totalSlides: totalSlides,
            startTime: Date(),
            endTime: nil,
            slideTimings: [:],
            interactions: [],
            pencilUsage: PencilUsageMetrics(),
            audienceEngagement: EngagementMetrics()
        )

        currentSession = session
        isRecording = true
        slideStartTime = Date()
        currentSlideIndex = 0

        Logger.shared.info("Started presentation analytics session", category: "Analytics")
    }

    @MainActor
    func endSession() {
        guard var session = currentSession else { return }

        session.endTime = Date()
        session.slideTimings = slideTimings

        sessionHistory.append(session)
        saveSessionHistory()
        generateInsights(from: session)

        currentSession = nil
        isRecording = false
        slideTimings.removeAll()

        Logger.shared.info("Ended presentation analytics session", category: "Analytics")
    }

    func recordSlideChange(to slideIndex: Int) {
        guard isRecording else { return }

        // Record timing for previous slide
        if let startTime = slideStartTime {
            let duration = Date().timeIntervalSince(startTime)
            slideTimings[currentSlideIndex] = duration
        }

        // Start timing new slide
        currentSlideIndex = slideIndex
        slideStartTime = Date()

        // Record interaction
        recordInteraction(.slideChange(from: currentSlideIndex, to: slideIndex))
    }

    func recordInteraction(_ interaction: PresentationInteraction) {
        currentSession?.interactions.append(InteractionEvent(
            type: interaction,
            timestamp: Date(),
            slideIndex: currentSlideIndex
        ))
    }

    // MARK: - Apple Pencil Analytics

    func recordPencilUsage(pressure: Double, tilt: Double, tool: String) {
        guard isRecording else { return }

        currentSession?.pencilUsage.totalStrokes += 1
        currentSession?.pencilUsage.averagePressure =
            (currentSession?.pencilUsage.averagePressure ?? 0 + pressure) / 2
        currentSession?.pencilUsage.averageTilt =
            (currentSession?.pencilUsage.averageTilt ?? 0 + tilt) / 2

        if currentSession?.pencilUsage.toolsUsed[tool] != nil {
            currentSession?.pencilUsage.toolsUsed[tool]! += 1
        } else {
            currentSession?.pencilUsage.toolsUsed[tool] = 1
        }
    }

    func recordSqueezeGesture(action: String) {
        currentSession?.pencilUsage.squeezeGestures += 1
        recordInteraction(.squeezeGesture(action: action))
    }

    // MARK: - Analytics & Insights

    private func generateInsights(from session: PresentationSession) {
        var newInsights: [PresentationInsight] = []

        // Timing insights
        let averageSlideTime = session.slideTimings.values.reduce(0, +) / Double(session.slideTimings.count)
        if averageSlideTime > 120 { // 2 minutes
            newInsights.append(PresentationInsight(
                type: .timing,
                title: "Slow Pacing Detected",
                description: "Your average slide time was \(Int(averageSlideTime))s. Consider tightening your content.",
                severity: .warning,
                actionable: true,
                suggestions: ["Break complex slides into multiple slides", "Remove unnecessary details", "Practice transitions"]
            ))
        }

        // Pencil usage insights
        if session.pencilUsage.totalStrokes > 50 {
            newInsights.append(PresentationInsight(
                type: .interaction,
                title: "High Engagement with Annotations",
                description: "You used drawing tools \(session.pencilUsage.totalStrokes) times. Great for audience engagement!",
                severity: .positive,
                actionable: false,
                suggestions: []
            ))
        }

        // Slide distribution
        let slideRange = session.slideTimings.values.max()! - session.slideTimings.values.min()!
        if slideRange > 180 { // 3 minutes difference
            newInsights.append(PresentationInsight(
                type: .pacing,
                title: "Inconsistent Slide Timing",
                description: "Some slides took much longer than others. Consider balancing content.",
                severity: .warning,
                actionable: true,
                suggestions: ["Review slide content density", "Practice timing for each section", "Add time markers to notes"]
            ))
        }

        insights.append(contentsOf: newInsights)
    }

    // MARK: - Data Persistence

    private func saveSessionHistory() {
        // Save to UserDefaults or Core Data
    }

    private func loadSessionHistory() {
        // Load from UserDefaults or Core Data
    }
}

// MARK: - Analytics View

struct PresentationAnalyticsView: View {
    @ObservedObject private var analytics = PresentationAnalytics.shared
    @State private var selectedTimeframe: AnalyticsTimeframe = .week
    @State private var showingSessionDetail = false
    @State private var selectedSession: PresentationSession?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Current session status
                    if analytics.isRecording {
                        currentSessionCard
                    }

                    // Analytics overview
                    analyticsOverview

                    // Insights section
                    insightsSection

                    // Session history
                    sessionHistorySection
                }
                .padding()
            }
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Export Data") { exportAnalytics() }
                        Button("Clear History") { clearHistory() }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(item: $selectedSession) { session in
                SessionDetailView(session: session)
            }
        }
    }

    private var currentSessionCard: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Recording Session")
                        .font(.headline)
                        .fontWeight(.semibold)

                    if let session = analytics.currentSession {
                        Text(session.presentationName)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Recording indicator
                HStack(spacing: 6) {
                    Circle()
                        .fill(.red)
                        .frame(width: 8, height: 8)
                        .scaleEffect(1.5)
                        .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: analytics.isRecording)

                    Text("LIVE")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.red)
                }
            }

            if let session = analytics.currentSession {
                HStack(spacing: 20) {
                    MetricCard(
                        title: "Duration",
                        value: String(format: "%.0f:%.0f", session.duration / 60, session.duration.truncatingRemainder(dividingBy: 60)),
                        icon: "clock",
                        color: .blue
                    )

                    MetricCard(
                        title: "Slide",
                        value: "\(session.currentSlide)/\(session.totalSlides)",
                        icon: "doc.text",
                        color: .green
                    )

                    MetricCard(
                        title: "Annotations",
                        value: "\(session.pencilUsage.totalStrokes)",
                        icon: "pencil.tip",
                        color: .orange
                    )
                }
            }
        }
        .padding()
        .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(.blue, lineWidth: 2)
        )
    }

    private var analyticsOverview: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Overview")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Picker("Timeframe", selection: $selectedTimeframe) {
                    ForEach(AnalyticsTimeframe.allCases, id: \.self) { timeframe in
                        Text(timeframe.rawValue).tag(timeframe)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .frame(width: 200)
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                OverviewCard(
                    title: "Total Sessions",
                    value: "\(analytics.sessionHistory.count)",
                    change: "+2 this week",
                    trend: .up,
                    color: .blue
                )

                OverviewCard(
                    title: "Avg Duration",
                    value: averageDuration,
                    change: "-5min vs last week",
                    trend: .down,
                    color: .green
                )

                OverviewCard(
                    title: "Apple Pencil Usage",
                    value: "\(totalPencilStrokes)",
                    change: "+40% vs last week",
                    trend: .up,
                    color: .orange
                )

                OverviewCard(
                    title: "Engagement Score",
                    value: "\(engagementScore)/100",
                    change: "+8 vs last week",
                    trend: .up,
                    color: .purple
                )
            }
        }
    }

    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Insights")
                .font(.headline)
                .fontWeight(.semibold)

            if analytics.insights.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "lightbulb")
                        .font(.title)
                        .foregroundColor(.secondary)

                    Text("No insights yet")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text("Complete a few presentations to get personalized insights")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(analytics.insights.prefix(3), id: \.id) { insight in
                        InsightCard(insight: insight)
                    }
                }
            }
        }
    }

    private var sessionHistorySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recent Sessions")
                .font(.headline)
                .fontWeight(.semibold)

            LazyVStack(spacing: 12) {
                ForEach(analytics.sessionHistory.prefix(5), id: \.id) { session in
                    SessionCard(session: session) {
                        selectedSession = session
                        showingSessionDetail = true
                    }
                }
            }
        }
    }

    // MARK: - Computed Properties

    private var averageDuration: String {
        let sessions = analytics.sessionHistory
        guard !sessions.isEmpty else { return "0m" }

        let totalDuration = sessions.map(\.duration).reduce(0, +)
        let average = totalDuration / Double(sessions.count)
        return String(format: "%.0fm", average / 60)
    }

    private var totalPencilStrokes: Int {
        analytics.sessionHistory.reduce(0) { $0 + $1.pencilUsage.totalStrokes }
    }

    private var engagementScore: Int {
        // Calculate engagement score based on various metrics
        let sessions = analytics.sessionHistory
        guard !sessions.isEmpty else { return 0 }

        let averageInteractions = sessions.reduce(0) { $0 + $1.interactions.count } / sessions.count
        let averagePencilUsage = sessions.reduce(0) { $0 + $1.pencilUsage.totalStrokes } / sessions.count

        return min(100, (averageInteractions * 2) + (averagePencilUsage / 5))
    }

    // MARK: - Actions

    private func exportAnalytics() {
        // Export analytics data
    }

    private func clearHistory() {
        analytics.sessionHistory.removeAll()
        analytics.insights.removeAll()
    }
}

// MARK: - Supporting Views

struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)

            Text(value)
                .font(.headline)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct OverviewCard: View {
    let title: String
    let value: String
    let change: String
    let trend: TrendDirection
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)

            HStack(spacing: 4) {
                Image(systemName: trend.icon)
                    .font(.caption)
                    .foregroundColor(trend.color)

                Text(change)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Data Models

struct PresentationSession: Identifiable {
    let id: UUID
    let presentationName: String
    let totalSlides: Int
    let startTime: Date
    var endTime: Date?
    var slideTimings: [Int: TimeInterval]
    var interactions: [InteractionEvent]
    var pencilUsage: PencilUsageMetrics
    var audienceEngagement: EngagementMetrics

    var duration: TimeInterval {
        (endTime ?? Date()).timeIntervalSince(startTime)
    }

    var currentSlide: Int {
        slideTimings.keys.max() ?? 0
    }
}

struct InteractionEvent: Identifiable {
    let id = UUID()
    let type: PresentationInteraction
    let timestamp: Date
    let slideIndex: Int
}

enum PresentationInteraction {
    case slideChange(from: Int, to: Int)
    case squeezeGesture(action: String)
    case drawing(tool: String)
    case laserPointer
    case zoomGesture
    case annotationCreated
}

struct PencilUsageMetrics {
    var totalStrokes: Int = 0
    var averagePressure: Double = 0.0
    var averageTilt: Double = 0.0
    var squeezeGestures: Int = 0
    var toolsUsed: [String: Int] = [:]
}

struct EngagementMetrics {
    var totalInteractions: Int = 0
    var uniqueTools: Set<String> = []
    var annotationTime: TimeInterval = 0
}

struct PresentationInsight: Identifiable {
    let id = UUID()
    let type: InsightType
    let title: String
    let description: String
    let severity: InsightSeverity
    let actionable: Bool
    let suggestions: [String]
}

enum InsightType {
    case timing, interaction, pacing, engagement
}

enum InsightSeverity {
    case positive, neutral, warning, critical

    var color: Color {
        switch self {
        case .positive: return .green
        case .neutral: return .blue
        case .warning: return .orange
        case .critical: return .red
        }
    }
}

enum AnalyticsTimeframe: String, CaseIterable {
    case week = "Week"
    case month = "Month"
    case quarter = "Quarter"
}

enum TrendDirection {
    case up, down, neutral

    var icon: String {
        switch self {
        case .up: return "arrow.up.right"
        case .down: return "arrow.down.right"
        case .neutral: return "arrow.right"
        }
    }

    var color: Color {
        switch self {
        case .up: return .green
        case .down: return .red
        case .neutral: return .secondary
        }
    }
}

struct InsightCard: View {
    let insight: PresentationInsight

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(insight.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Spacer()

                Circle()
                    .fill(insight.severity.color)
                    .frame(width: 8, height: 8)
            }

            Text(insight.description)
                .font(.caption)
                .foregroundColor(.secondary)

            if insight.actionable && !insight.suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Suggestions:")
                        .font(.caption)
                        .fontWeight(.medium)

                    ForEach(insight.suggestions.prefix(2), id: \.self) { suggestion in
                        Text("• \(suggestion)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct SessionCard: View {
    let session: PresentationSession
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.presentationName)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Text(session.startTime.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(String(format: "%.0f:%.0f", session.duration / 60, session.duration.truncatingRemainder(dividingBy: 60)))
                        .font(.caption)
                        .fontWeight(.medium)

                    Text("\(session.totalSlides) slides")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

struct SessionDetailView: View {
    let session: PresentationSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Session overview
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Session Overview")
                            .font(.headline)

                        // Add detailed session metrics here
                    }
                    .padding()
                }
            }
            .navigationTitle(session.presentationName)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    PresentationAnalyticsView()
}
