import SwiftUI

struct ModernSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var state: PresentationState
    @State private var autoAdvanceInterval: Double = 30.0
    @State private var enableAutoSave: Bool = true
    @State private var enableHapticFeedback: Bool = true
    @State private var preferredOrientation: PreferredOrientation = .automatic
    @State private var slideTransition: SlideTransition = .slide
    @State private var showAdvancedSettings = false
    @State private var exportFormat: ExportFormat = .pdf
    @State private var showResetAlert = false
    @State private var showLayoutCustomization = false

    enum PreferredOrientation: String, CaseIterable {
        case automatic = "Automatic"
        case landscape = "Landscape"
        case portrait = "Portrait"

        var systemImage: String {
            switch self {
            case .automatic: return "iphone.gen3.radiowaves.left.and.right"
            case .landscape: return "iphone.gen3.landscape"
            case .portrait: return "iphone.gen3"
            }
        }
    }

    enum SlideTransition: String, CaseIterable {
        case slide = "Slide"
        case fade = "Fade"
        case scale = "Scale"
        case none = "None"

        var systemImage: String {
            switch self {
            case .slide: return "arrow.right"
            case .fade: return "circle.dotted"
            case .scale: return "arrow.up.and.down.and.arrow.left.and.right"
            case .none: return "minus"
            }
        }
    }

    enum ExportFormat: String, CaseIterable {
        case pdf = "PDF"
        case html = "HTML"
        case markdown = "Markdown"

        var systemImage: String {
            switch self {
            case .pdf: return "doc.richtext"
            case .html: return "globe"
            case .markdown: return "doc.text"
            }
        }
    }

    var body: some View {
        NavigationView {
            List {
                // Presentation Settings
                Section {
                    presentationSettings
                } header: {
                    Text("Presentation")
                }

                // Display Settings
                Section {
                    displaySettings
                } header: {
                    Text("Display")
                }

                // Layout Customization Section
                Section {
                    layoutSettings
                } header: {
                    Text("Layout & Interface")
                }

                // Apple Pencil Settings
                ApplePencilSettingsView()

                // Advanced Settings
                Section {
                    advancedSettings
                } header: {
                    Text("Advanced")
                }

                // Export Settings
                Section {
                    exportSettings
                } header: {
                    Text("Export")
                }

                // App Information
                Section {
                    appInformation
                } header: {
                    Text("About")
                }

                // Reset Section
                Section {
                    resetSection
                } header: {
                    Text("Reset")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            loadSettings()
        }
        .sheet(isPresented: $showLayoutCustomization) {
            LayoutCustomizationView()
        }
        .alert("Reset Settings", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                resetAllSettings()
            }
        } message: {
            Text("This will reset all settings to their default values. This action cannot be undone.")
        }
    }

    // MARK: - Presentation Settings
    private var presentationSettings: some View {
        Group {
            // Auto-advance toggle
            Toggle("Auto-advance Slides", isOn: $state.isAutoAdvanceEnabled)
                .tint(.blue)

            // Auto-advance interval
            if state.isAutoAdvanceEnabled {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Auto-advance Interval")
                        Spacer()
                        Text("\(Int(autoAdvanceInterval))s")
                            .foregroundColor(.secondary)
                    }

                    Slider(value: $autoAdvanceInterval, in: 5...120, step: 5)
                        .tint(.blue)
                        .onChange(of: autoAdvanceInterval) { _, value in
                            state.autoAdvanceInterval = value
                        }
                }
            }

            // Slide transition
            Picker("Slide Transition", selection: $slideTransition) {
                ForEach(SlideTransition.allCases, id: \.self) { transition in
                    Label(transition.rawValue, systemImage: transition.systemImage)
                        .tag(transition)
                }
            }

            // Haptic feedback
            Toggle("Haptic Feedback", isOn: $enableHapticFeedback)
                .tint(.blue)
        }
    }

    // MARK: - Display Settings
    private var displaySettings: some View {
        Group {
            // Preferred orientation
            Picker("Preferred Orientation", selection: $preferredOrientation) {
                ForEach(PreferredOrientation.allCases, id: \.self) { orientation in
                    Label(orientation.rawValue, systemImage: orientation.systemImage)
                        .tag(orientation)
                }
            }

            // Zoom settings
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Default Zoom Level")
                    Spacer()
                    Text("\(Int(state.slideZoomScale * 100))%")
                        .foregroundColor(.secondary)
                }

                Slider(value: $state.slideZoomScale, in: 0.5...3.0, step: 0.1)
                    .tint(.blue)
            }

            // Keep screen awake
            Toggle("Keep Screen Awake", isOn: .constant(true))
                .tint(.blue)
                .disabled(true)
        }
    }

    // MARK: - Layout Settings
    private var layoutSettings: some View {
        Group {
            // Layout Customization Button
            Button(action: { showLayoutCustomization = true }) {
                HStack {
                    Image(systemName: "rectangle.3.group")
                        .foregroundColor(.blue)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Customize Layout")
                        Text("Arrange presentation components")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Show controls by default
            Toggle("Show Controls by Default", isOn: .constant(true))
                .tint(.blue)

            // Component visibility quick toggles
            VStack(alignment: .leading, spacing: 8) {
                Text("Default Component Visibility")
                    .font(.subheadline)
                    .fontWeight(.medium)

                VStack(spacing: 6) {
                    HStack {
                        Text("Next Slide Preview")
                        Spacer()
                        Toggle("", isOn: .constant(true))
                            .labelsHidden()
                    }

                    HStack {
                        Text("Notes Panel")
                        Spacer()
                        Toggle("", isOn: .constant(true))
                            .labelsHidden()
                    }

                    HStack {
                        Text("Progress Bar")
                        Spacer()
                        Toggle("", isOn: .constant(true))
                            .labelsHidden()
                    }

                    HStack {
                        Text("Timer")
                        Spacer()
                        Toggle("", isOn: .constant(false))
                            .labelsHidden()
                    }

                    HStack {
                        Text("Slide Counter")
                        Spacer()
                        Toggle("", isOn: .constant(false))
                            .labelsHidden()
                    }
                }
                .font(.caption)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Advanced Settings
    private var advancedSettings: some View {
        Group {
            // Auto-save
            Toggle("Auto-save Notes", isOn: $enableAutoSave)
                .tint(.blue)

            // Performance mode
            Toggle("Performance Mode", isOn: .constant(false))
                .tint(.blue)

            // Debug mode
            #if DEBUG
            Toggle("Debug Mode", isOn: .constant(true))
                .tint(.blue)
            #endif

            // Cache management
            Button(action: clearCache) {
                HStack {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                    Text("Clear Cache")
                    Spacer()
                }
            }
        }
    }

    // MARK: - Export Settings
    private var exportSettings: some View {
        Group {
            // Default export format
            Picker("Default Export Format", selection: $exportFormat) {
                ForEach(ExportFormat.allCases, id: \.self) { format in
                    Label(format.rawValue, systemImage: format.systemImage)
                        .tag(format)
                }
            }

            // Include notes in export
            Toggle("Include Notes in Export", isOn: .constant(true))
                .tint(.blue)

            // Export quality
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Export Quality")
                    Spacer()
                    Text("High")
                        .foregroundColor(.secondary)
                }

                Slider(value: .constant(0.9), in: 0.1...1.0, step: 0.1)
                    .tint(.blue)
            }
        }
    }

    // MARK: - App Information
    private var appInformation: some View {
        Group {
            // Version info
            HStack {
                Text("Version")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown")
                    .foregroundColor(.secondary)
            }

            // Build number
            HStack {
                Text("Build")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "Unknown")
                    .foregroundColor(.secondary)
            }

        }
    }

    // MARK: - Reset Section
    private var resetSection: some View {
        Group {
            Button(action: { showResetAlert = true }) {
                HStack {
                    Image(systemName: "arrow.counterclockwise")
                        .foregroundColor(.red)
                    Text("Reset All Settings")
                        .foregroundColor(.red)
                    Spacer()
                }
            }
        }
    }

    // MARK: - Helper Functions
    private func loadSettings() {
        autoAdvanceInterval = state.autoAdvanceInterval
        // Load other settings from UserDefaults or state
    }

    private func clearCache() {
        // Implement cache clearing logic
        let cacheURL = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        try? FileManager.default.removeItem(at: cacheURL)
    }

    private func resetAllSettings() {
        // Reset all settings to defaults
        state.isAutoAdvanceEnabled = false
        state.autoAdvanceInterval = 30.0
        state.slideZoomScale = 1.0
        autoAdvanceInterval = 30.0
        enableAutoSave = true
        enableHapticFeedback = true
        preferredOrientation = .automatic
        slideTransition = .slide
        exportFormat = .pdf
    }
}

// MARK: - Statistics View
struct StatisticsView: View {
    let presentations: [Presentation]
    @Environment(\.dismiss) private var dismiss

    private var totalSlides: Int {
        presentations.reduce(0) { $0 + $1.slides.count }
    }

    private var totalNotes: Int {
        presentations.reduce(0) { total, presentation in
            total + presentation.slides.filter { !$0.notes.isEmpty }.count
        }
    }

    private var averageSlidesPerPresentation: Double {
        guard !presentations.isEmpty else { return 0 }
        return Double(totalSlides) / Double(presentations.count)
    }

    private var largestPresentation: Presentation? {
        presentations.max { $0.slides.count < $1.slides.count }
    }

    private var smallestPresentation: Presentation? {
        presentations.min { $0.slides.count < $1.slides.count }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Overview Cards
                    overviewCards

                    // Charts Section
                    chartsSection

                    // Detailed Statistics
                    detailedStatistics
                }
                .padding(20)
            }
            .navigationTitle("Statistics")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private var overviewCards: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 16) {
            StatCard(
                title: "Presentations",
                value: "\(presentations.count)",
                icon: "doc.on.doc",
                color: .blue
            )

            StatCard(
                title: "Total Slides",
                value: "\(totalSlides)",
                icon: "doc.text",
                color: .green
            )

            StatCard(
                title: "Notes",
                value: "\(totalNotes)",
                icon: "note.text",
                color: .orange
            )

            StatCard(
                title: "Average",
                value: String(format: "%.1f", averageSlidesPerPresentation),
                icon: "chart.bar",
                color: .purple
            )
        }
    }

    private var chartsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Presentation Sizes")
                .font(.headline)
                .fontWeight(.semibold)

            // Simple bar chart representation
            VStack(spacing: 8) {
                ForEach(presentations.prefix(5), id: \.id) { presentation in
                    HStack {
                        Text(presentation.fileName)
                            .font(.caption)
                            .lineLimit(1)
                            .frame(width: 120, alignment: .leading)

                        GeometryReader { geometry in
                            HStack(spacing: 0) {
                                Rectangle()
                                    .fill(.blue.opacity(0.7))
                                    .frame(width: CGFloat(presentation.slides.count) / CGFloat(largestPresentation?.slides.count ?? 1) * geometry.size.width)

                                Spacer(minLength: 0)
                            }
                        }
                        .frame(height: 20)

                        Text("\(presentation.slides.count)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .frame(width: 30, alignment: .trailing)
                    }
                }
            }
            .padding(16)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var detailedStatistics: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Detailed Statistics")
                .font(.headline)
                .fontWeight(.semibold)

            VStack(spacing: 12) {
                if let largest = largestPresentation {
                    DetailRow(
                        title: "Largest Presentation",
                        value: "\(largest.fileName) (\(largest.slides.count) slides)",
                        icon: "arrow.up"
                    )
                }

                if let smallest = smallestPresentation {
                    DetailRow(
                        title: "Smallest Presentation",
                        value: "\(smallest.fileName) (\(smallest.slides.count) slides)",
                        icon: "arrow.down"
                    )
                }

                DetailRow(
                    title: "Notes Coverage",
                    value: String(format: "%.1f%%", Double(totalNotes) / Double(totalSlides) * 100),
                    icon: "percent"
                )

                DetailRow(
                    title: "Storage Used",
                    value: "~\(estimatedStorageSize()) MB",
                    icon: "internaldrive"
                )
            }
            .padding(16)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func estimatedStorageSize() -> String {
        let totalContent = presentations.reduce(0) { total, presentation in
            total + presentation.slides.reduce(0) { $0 + $1.content.count + $1.notes.count }
        }
        let sizeInMB = Double(totalContent) / (1024 * 1024)
        return String(format: "%.1f", max(0.1, sizeInMB))
    }
}

// MARK: - Supporting Views
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)

                Spacer()
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct DetailRow: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(.blue)
                .frame(width: 20)

            Text(title)
                .font(.body)
                .foregroundColor(.primary)

            Spacer()

            Text(value)
                .font(.body)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    ModernSettingsView()
        .environmentObject(PresentationState())
}
