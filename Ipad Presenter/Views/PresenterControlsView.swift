import SwiftUI
import Foundation

struct PresenterControlsView: View {
    @EnvironmentObject private var state: PresentationState
    @EnvironmentObject var externalDisplayManager: ExternalDisplayManager
    let onSave: () -> Void
    let onDismiss: () -> Void

    @State private var showNotes: Bool = true
    @State private var showNextSlide: Bool = true
    @State private var nextSlideCardHeight: CGFloat = 180
    @State private var showNotesMenu = false
    @State private var showExportSheet = false
    @State private var exportText = ""
    @State private var showSlideOverview = false

    private var notesBinding: Binding<String> {
        Binding<String>(
            get: { state.currentSlide?.notes ?? "" },
            set: { value in state.updateNotes(value); onSave() }
        )
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 36) {
                    if let presentation = state.activePresentation {
                        // Header with presentation info
                        presentationHeader(presentation: presentation, geometry: geometry)

                        // Toggle bar for Notizen & Nächste Folie
                        HStack(spacing: 12) {
                            ToggleButton(
                                systemName: "note.text",
                                text: "Notizen",
                                isActive: $showNotes
                            )
                            ToggleButton(
                                systemName: "arrow.right.circle",
                                text: "Nächste",
                                isActive: $showNextSlide
                            )

                            // Slide Overview Button
                            Button(action: {
                                showSlideOverview = true
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "list.number")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text("Übersicht")
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(.blue.opacity(0.6))
                                .cornerRadius(20)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                        // Add more space below toggles
                        Spacer().frame(height: 32)

                        // Main content area
                        VStack(spacing: 44) {
                            // Nächste Folie Card (with height reporting)
                            if showNextSlide {
                                CardView {
                                    HStack {
                                        Image(systemName: "arrow.right.circle.fill")
                                            .foregroundColor(.blue)
                                        Text("Nächste Folie")
                                            .font(.headline)
                                        Spacer()
                                    }
                                    nextSlidePreview(geometry: geometry)
                                }
                                .padding(.horizontal, 12)
                                .background(
                                    GeometryReader { proxy in
                                        Color.clear.preference(key: CardHeightPreferenceKey.self, value: proxy.size.height)
                                    }
                                )
                                if state.nextSlide != nil {
                                    Spacer().frame(height: 44)
                                }
                            }
                            // Notizen Card (mit verbesserter Funktionalität)
                            if showNotes {
                                enhancedNotesCard(geometry: geometry)
                            }
                            // Fortschritt & Zeit Card (always visible)
                            CardView {
                                HStack(alignment: .center) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Fortschritt")
                                            .font(.headline)
                                        ProgressView(value: Double(state.currentSlideIndex + 1), total: Double(presentation.slides.count))
                                            .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                                            .scaleEffect(y: 2)
                                        Text("\(state.currentSlideIndex + 1) von \(presentation.slides.count)")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 8) {
                                        Text("Zeit")
                                            .font(.headline)
                                        Text(formattedElapsedTime)
                                            .font(.title2)
                                            .bold()
                                            .foregroundColor(.blue)
                                    }
                                }
                            }
                        }
                        .onPreferenceChange(CardHeightPreferenceKey.self) { value in
                            nextSlideCardHeight = value
                        }
                    }
                }
                .padding(.horizontal, max(20, geometry.size.width * 0.05))
                .padding(.vertical, 24)
            }
            .background(
                LinearGradient(
                    colors: [.black, .black.opacity(0.8)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .sheet(isPresented: $showExportSheet) {
                NotesExportSheet(notesText: exportText)
            }
            .sheet(isPresented: $showSlideOverview) {
                SlideOverviewView(onSave: onSave)
                    .environmentObject(state)
            }
        }
    }

    @ViewBuilder
    private func presentationHeader(presentation: Presentation, geometry: GeometryProxy) -> some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(presentation.fileName)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)

                    Text("Präsentation läuft")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                }

                Spacer()

                // Timer display
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "clock.fill")
                            .foregroundStyle(.blue)
                        Text(formattedCurrentTime)
                            .font(.system(.title3, design: .monospaced, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "timer")
                            .foregroundStyle(.green)
                        Text(formattedElapsedTime)
                            .font(.system(.body, design: .monospaced, weight: .medium))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
                .cornerRadius(20)
            }

            // Progress indicator
            progressIndicator(presentation: presentation)
        }
        .padding(24)
        .glassCardStyle()
    }

    @ViewBuilder
    private func progressIndicator(presentation: Presentation) -> some View {
        let progress = Double(state.currentSlideIndex + 1) / Double(presentation.slides.count)

        VStack(spacing: 12) {
            HStack {
                Text("Folie \(state.currentSlideIndex + 1) von \(presentation.slides.count)")
                    .font(.system(.body, design: .rounded, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(.system(.body, design: .monospaced, weight: .semibold))
                    .foregroundStyle(.blue)
            }

            // Modern progress bar
            GeometryReader { progressGeometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.white.opacity(0.15))
                        .frame(height: 8)

                    // Progress
                    RoundedRectangle(cornerRadius: 6)
                        .fill(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: progressGeometry.size.width * progress, height: 8)
                        .animation(.easeInOut(duration: 0.3), value: progress)
                }
            }
            .frame(height: 8)
        }
    }

    @ViewBuilder
    private func nextSlidePreview(geometry: GeometryProxy) -> some View {
        let previewWidth = geometry.size.width > 800 ? geometry.size.width * 0.4 : geometry.size.width - 40
        let previewHeight = previewWidth * (9.0/16.0) // Enforce 16:9 aspect ratio

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Nächste Folie", systemImage: "arrow.right.circle.fill")
                    .font(.system(.headline, design: .rounded, weight: .semibold))
                    .foregroundStyle(.white)

                Spacer()

                if state.nextSlide == nil {
                    Label("Ende", systemImage: "flag.checkered")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.orange.opacity(0.2))
                        .cornerRadius(12)
                }
            }

            ZStack {
                // Preview background with 16:9 aspect ratio
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(.black.opacity(0.8))
                    .stroke(.white.opacity(0.2), lineWidth: 1)
                    .aspectRatio(16/9, contentMode: .fit)
                if let nextSlide = state.nextSlide {
                    EnhancedSlideView(
                        htmlContent: nextSlide.content,
                        isPreview: true,
                        isExternalDisplay: false,
                        availableSize: CGSize(width: previewWidth - 16, height: previewHeight - 16)
                    )
                    .frame(width: previewWidth - 32, height: previewHeight - 32)
                    .aspectRatio(16/9, contentMode: .fit)
                    .cornerRadius(16)
                    .clipped()
                    .overlay(
                        // Add a subtle overlay to indicate it's a preview
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(.white.opacity(0.1), lineWidth: 1)
                    )
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.green)

                        VStack(spacing: 8) {
                            Text("Präsentation beendet")
                                .font(.system(.title3, design: .rounded, weight: .semibold))
                                .foregroundStyle(.white)

                            Text("Das war die letzte Folie")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                }
            }
            .frame(width: previewWidth, height: previewHeight)
        }
        .padding(24)
        .glassCardStyle()
    }
      @ViewBuilder
    private func notesView(geometry: GeometryProxy) -> some View {
        let notesWidth = geometry.size.width > 800 ? geometry.size.width * 0.5 : geometry.size.width - 40
        let notesHeight: CGFloat = geometry.size.width > 800 ? (geometry.size.width * 0.4) * (9.0/16.0) : 200 // Match preview height for consistency

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Notizen", systemImage: "note.text")
                    .font(.system(.headline, design: .rounded, weight: .semibold))
                    .foregroundStyle(.white)

                Spacer()

                if !notesBinding.wrappedValue.isEmpty {
                    Text("\(notesBinding.wrappedValue.count) Zeichen")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.white.opacity(0.1))
                        .cornerRadius(8)
                }
            }

            ZStack(alignment: .topLeading) {
                // Enhanced TextEditor with better contrast and auto-save feedback
                TextEditor(text: notesBinding)
                    .hideScrollContentBackground()
                    .foregroundStyle(.white)
                    .font(.system(.body, design: .rounded))
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(.black.opacity(0.9))
                            .stroke(notesBinding.wrappedValue.isEmpty ? .white.opacity(0.2) : .blue.opacity(0.5), lineWidth: 1)
                    )
                    .colorScheme(.dark)
                    .overlay(
                        // Auto-save indicator
                        VStack {
                            HStack {
                                Spacer()
                                if !notesBinding.wrappedValue.isEmpty {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.caption2)
                                            .foregroundColor(.green)
                                        Text("Auto-Speichern")
                                            .font(.caption2)
                                            .foregroundColor(.green.opacity(0.8))
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(.green.opacity(0.1))
                                    .cornerRadius(8)
                                    .padding(8)
                                }
                            }
                            Spacer()
                        }
                    )

                // Placeholder
                if notesBinding.wrappedValue.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notizen für diese Folie...")
                            .foregroundStyle(.white.opacity(0.5))
                            .font(.system(.body, design: .rounded))

                        Text("Tippen Sie hier, um Notizen hinzuzufügen")
                            .foregroundStyle(.white.opacity(0.3))
                            .font(.caption)
                    }
                    .padding(20)
                    .allowsHitTesting(false)
                }
            }
            .frame(width: notesWidth, height: notesHeight)
        }
        .padding(24)
        .glassCardStyle()
    }

    // MARK: - Enhanced Notes Card
    @ViewBuilder
    private func enhancedNotesCard(geometry: GeometryProxy) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                // Enhanced header with notes stats and menu
                HStack {
                    Label("Notizen", systemImage: "note.text")
                        .font(.system(.headline, design: .rounded, weight: .semibold))
                        .foregroundStyle(.primary)

                    Spacer()

                    // Notes stats and menu
                    HStack(spacing: 8) {
                        if !notesBinding.wrappedValue.isEmpty {
                            Text("\(notesBinding.wrappedValue.count) Zeichen")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.secondary.opacity(0.1))
                                .cornerRadius(8)
                        }

                        // Total notes indicator
                        if state.getTotalNotesCount() > 0 {
                            Text("\(state.getTotalNotesCount()) Folien")
                                .font(.caption)
                                .foregroundStyle(.green)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.green.opacity(0.1))
                                .cornerRadius(8)
                        }

                        // Notes menu
                        Menu {
                            Button(action: {
                                exportText = state.exportAllNotes()
                                showExportSheet = true
                            }) {
                                Label("Alle Notizen exportieren", systemImage: "square.and.arrow.up")
                            }

                            Divider()

                            Button(action: {
                                state.copyNotesToNextSlide()
                            }) {
                                Label("Zu nächster Folie kopieren", systemImage: "doc.on.doc")
                            }
                            .disabled(!state.hasNotesForCurrentSlide() || state.currentSlideIndex >= (state.activePresentation?.slides.count ?? 0) - 1)

                            Divider()

                            Button(role: .destructive, action: {
                                state.clearAllNotes()
                            }) {
                                Label("Alle Notizen löschen", systemImage: "trash")
                            }
                            .disabled(state.getTotalNotesCount() == 0)

                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // Enhanced TextEditor
                ZStack(alignment: .topLeading) {
                    TextEditor(text: notesBinding)
                        .frame(height: 120)
                        .padding(8)
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(notesBinding.wrappedValue.isEmpty ? Color.clear : Color.blue.opacity(0.3), lineWidth: 1)
                        )
                        .onTapGesture {
                            // Improve text editor interaction
                        }

                    // Auto-save indicator
                    if !notesBinding.wrappedValue.isEmpty {
                        VStack {
                            HStack {
                                Spacer()
                                HStack(spacing: 4) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.caption2)
                                        .foregroundColor(.green)
                                    Text("Auto-Speichern")
                                        .font(.caption2)
                                        .foregroundColor(.green)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.green.opacity(0.1))
                                .cornerRadius(6)
                                .padding(8)
                            }
                            Spacer()
                        }
                    }

                    // Placeholder text
                    if notesBinding.wrappedValue.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Notizen für diese Folie...")
                                .foregroundStyle(.secondary)
                                .font(.system(.body, design: .rounded))

                            Text("Ihre Notizen werden automatisch gespeichert")
                                .foregroundStyle(.secondary.opacity(0.7))
                                .font(.caption)
                        }
                        .padding(16)
                        .allowsHitTesting(false)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(height: (showNextSlide ? nextSlideCardHeight : nil))
    }

    @ViewBuilder
    private func controlBar(presentation: Presentation, geometry: GeometryProxy) -> some View {
        HStack(spacing: 16) {
            Spacer()

            ControlButton(
                systemName: "chevron.left",
                label: "Zurück",
                isEnabled: state.currentSlideIndex > 0,
                action: { Task { @MainActor in state.goToPreviousSlide() } }
            )

            ControlButton(
                systemName: "chevron.right",
                label: "Weiter",
                isEnabled: state.currentSlideIndex < presentation.slides.count - 1,
                isPrimary: true,
                action: { Task { @MainActor in state.goToNextSlide() } }
            )

            Spacer()

            ControlButton(
                systemName: externalDisplayManager.isShowingWindow ? "tv.fill" : "tv.and.hifispeaker.fill",
                label: externalDisplayManager.isShowingWindow ? "Extern an" : "Extern aus",
                isEnabled: externalDisplayManager.isExternalDisplayConnected,
                isPrimary: externalDisplayManager.isShowingWindow,
                action: {
                    externalDisplayManager.toggleWindow()
                }
            )
            .opacity(externalDisplayManager.isExternalDisplayConnected ? 1.0 : 0.5)
            .shadow(color: externalDisplayManager.isShowingWindow ? .green.opacity(0.5) : .clear, radius: 10)
            .animation(.easeInOut, value: externalDisplayManager.isShowingWindow)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .glassCardStyle()
    }

    private var formattedElapsedTime: String {
        let minutes = Int(state.elapsedTime) / 60
        let seconds = Int(state.elapsedTime) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var formattedCurrentTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: Date())
    }
}

// MARK: - Custom Button Component

struct ControlButton: View {
    let systemName: String
    let label: String
    let isEnabled: Bool
    var isPrimary: Bool = false
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            if isEnabled {
                action()
            }
        }) {
            VStack(spacing: 4) {
                Image(systemName: systemName)
                    .font(.system(size: 22, weight: .bold))
                Text(label)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
            }
            .foregroundColor(isEnabled ? (isPrimary ? .white : .white.opacity(0.9)) : .gray.opacity(0.7))
            .frame(width: 64, height: 64)
            .background(
                Circle()
                    .fill(buttonBackgroundColor)
            )
            .scaleEffect(isPressed ? 0.9 : 1.0)
        }
        .disabled(!isEnabled)
        .buttonStyle(PlainButtonStyle())
        .pressEvents { // Using custom press events for better animation control
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                isPressed = true
            }
        } onRelease: {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                isPressed = false
            }
        }
    }

    private var buttonBackgroundColor: Color {
        if !isEnabled {
            return .white.opacity(0.1)
        }
        return isPrimary ? .blue : .white.opacity(0.2)
    }
}

// MARK: - View Helpers

// A helper to get precise press and release events on a button
struct PressActions: ViewModifier {
    var onPress: () -> Void
    var onRelease: () -> Void

    func body(content: Content) -> some View {
        content
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged({ _ in onPress() })
                    .onEnded({ _ in onRelease() })
            )
    }
}

// MARK: - Toggle Button Component
struct ToggleButton: View {
    let systemName: String
    let text: String
    @Binding var isActive: Bool

    var body: some View {
        Button(action: {
            isActive.toggle()
        }) {
            HStack(spacing: 6) {
                Image(systemName: systemName)
                    .font(.system(size: 14, weight: .medium))
                Text(text)
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundColor(isActive ? .white : .primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isActive ? Color.accentColor : Color(.systemGray5))
            )
        }
        .buttonStyle(.plain)
    }
}

// Add CardView helper at the end of the file:
struct CardView<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(20)
        .background(.ultraThinMaterial)
        .cornerRadius(24)
        .shadow(color: .black.opacity(0.08), radius: 12, x: 0, y: 4)
    }
}

struct CardHeightPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 180
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
