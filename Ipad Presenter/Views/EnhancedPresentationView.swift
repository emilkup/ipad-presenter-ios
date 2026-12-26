import SwiftUI
import PencilKit

struct EnhancedPresentationView: View {
    @ObservedObject private var pencilManager = ApplePencilManager.shared
    @State private var isDrawingMode = false
    @State private var showingOverview = false
    @State private var currentSlideIndex = 0
    @State private var isLaserMode = false
    @State private var laserPosition: CGPoint = .zero
    @State private var showingDrawingTools = false
    @State private var canvasView = PKCanvasView()
    @State private var lastSqueezeAction: Date?

    let slides: [String] // Array of slide content or identifiers

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Main slide content
                slideContent(geometry: geometry)

                // Drawing overlay
                if isDrawingMode {
                    drawingOverlay(geometry: geometry)
                }

                // Laser pointer overlay
                if isLaserMode {
                    laserOverlay(geometry: geometry)
                }

                // Apple Pencil Pro status indicator
                if pencilManager.isSqueezing {
                    squeezeIndicator
                }

                // Floating drawing tools
                if showingDrawingTools {
                    drawingToolsPanel
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerNextSlide)) { _ in
            nextSlide()
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerPreviousSlide)) { _ in
            previousSlide()
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerLaserToggle)) { _ in
            toggleLaser()
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerDrawingToggle)) { _ in
            toggleDrawingMode()
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerShowOverview)) { _ in
            showOverview()
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerSwitchTool)) { _ in
            switchDrawingTool()
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerUndo)) { _ in
            undoDrawing()
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerPresenterMode)) { _ in
            togglePresenterMode()
        }
        .gesture(
            pencilManager.pencilModel.supportsHover ? hoverGesture : nil
        )
        .sheet(isPresented: $showingOverview) {
            SlideOverviewSheet(
                slides: slides,
                currentIndex: $currentSlideIndex,
                onSlideSelected: { index in
                    currentSlideIndex = index
                    showingOverview = false
                }
            )
        }
    }

    private func slideContent(geometry: GeometryProxy) -> some View {
        VStack {
            // Slide content area
            RoundedRectangle(cornerRadius: 16)
                .fill(.white)
                .overlay(
                    // This would contain the actual slide content
                    VStack {
                        Text("Slide \(currentSlideIndex + 1)")
                            .font(.title)
                            .fontWeight(.bold)

                        Text("Enhanced with Apple Pencil Pro Support")
                            .font(.headline)
                            .foregroundColor(.secondary)

                        if !slides.isEmpty && currentSlideIndex < slides.count {
                            Text(slides[currentSlideIndex])
                                .font(.body)
                                .padding()
                        }

                        Spacer()

                        // Pencil state indicators
                        if pencilManager.isPencilConnected {
                            HStack(spacing: 16) {
                                VStack(spacing: 4) {
                                    Text("Pressure")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    ProgressView(value: pencilManager.pencilPressure)
                                        .frame(width: 80)
                                }

                                VStack(spacing: 4) {
                                    Text("Tilt")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    ProgressView(value: pencilManager.pencilTilt)
                                        .frame(width: 80)
                                }

                                if pencilManager.pencilModel.supportsSqueeze {
                                    VStack(spacing: 4) {
                                        Text("Squeeze")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        ProgressView(value: pencilManager.squeezeIntensity)
                                            .frame(width: 80)
                                    }
                                }
                            }
                            .padding()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding()
                )
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)

            // Navigation controls
            navigationControls
        }
        .padding()
    }

    private var navigationControls: some View {
        HStack(spacing: 20) {
            Button(action: previousSlide) {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.title)
                    .foregroundColor(.blue)
            }
            .disabled(currentSlideIndex == 0)

            Text("\(currentSlideIndex + 1) / \(slides.count)")
                .font(.headline)
                .fontWeight(.semibold)

            Button(action: nextSlide) {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title)
                    .foregroundColor(.blue)
            }
            .disabled(currentSlideIndex >= slides.count - 1)

            Spacer()

            // Mode toggles
            Button(action: toggleDrawingMode) {
                Image(systemName: isDrawingMode ? "pencil.tip.crop.circle.fill" : "pencil.tip.crop.circle")
                    .font(.title2)
                    .foregroundColor(isDrawingMode ? .orange : .gray)
            }

            Button(action: toggleLaser) {
                Image(systemName: isLaserMode ? "target" : "target")
                    .font(.title2)
                    .foregroundColor(isLaserMode ? .red : .gray)
            }

            Button(action: { showingDrawingTools.toggle() }) {
                Image(systemName: "slider.horizontal.3")
                    .font(.title2)
                    .foregroundColor(.blue)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func drawingOverlay(geometry: GeometryProxy) -> some View {
        ZStack {
            // Semi-transparent overlay
            Color.black.opacity(0.1)

            // Drawing canvas would go here
            RoundedRectangle(cornerRadius: 16)
                .stroke(.blue, lineWidth: 2)
                .overlay(
                    Text("Drawing Mode Active")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(8)
                        .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                        .position(x: geometry.size.width - 80, y: 30)
                )
        }
    }

    private func laserOverlay(geometry: GeometryProxy) -> some View {
        ZStack {
            // Laser pointer dot
            Circle()
                .fill(.red)
                .frame(width: 20, height: 20)
                .position(laserPosition)
                .shadow(color: .red, radius: 10)
                .animation(.easeInOut(duration: 0.1), value: laserPosition)

            // Laser mode indicator
            HStack {
                Image(systemName: "target")
                    .foregroundColor(.red)
                Text("Laser Mode")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            .padding(8)
            .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            .position(x: 80, y: 30)
        }
        .gesture(
            DragGesture()
                .onChanged { value in
                    laserPosition = value.location
                }
        )
    }

    private var squeezeIndicator: some View {
        VStack {
            HStack {
                Spacer()

                VStack(spacing: 8) {
                    Image(systemName: "hand.tap.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                        .scaleEffect(1.2)
                        .animation(.easeInOut(duration: 0.3).repeatForever(autoreverses: true), value: pencilManager.isSqueezing)

                    Text("Squeeze Detected")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)

                    Text(pencilManager.squeezeAction.rawValue)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(12)
                .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.blue, lineWidth: 2)
                )
            }
            .padding()

            Spacer()
        }
    }

    private var drawingToolsPanel: some View {
        VStack {
            Spacer()

            HStack {
                Spacer()

                EnhancedDrawingToolsView(
                    onToolChanged: { tool in
                        // Handle tool change
                        HapticFeedback.selection()
                    },
                    onColorChanged: { color in
                        // Handle color change
                        HapticFeedback.selection()
                    },
                    onStrokeWidthChanged: { width in
                        // Handle stroke width change
                        HapticFeedback.selection()
                    }
                )
                .frame(width: 300, height: 400)
            }
            .padding()
        }
    }

    private var hoverGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                // Handle Apple Pencil hover
                if pencilManager.pencilModel.supportsHover {
                    // Show hover preview or effects
                }
            }
    }

    // MARK: - Actions

    private func nextSlide() {
        guard currentSlideIndex < slides.count - 1 else { return }

        withAnimation(.spring()) {
            currentSlideIndex += 1
        }

        HapticFeedback.impact(.light)
        recordSqueezeAction()
    }

    private func previousSlide() {
        guard currentSlideIndex > 0 else { return }

        withAnimation(.spring()) {
            currentSlideIndex -= 1
        }

        HapticFeedback.impact(.light)
        recordSqueezeAction()
    }

    private func toggleLaser() {
        withAnimation(.spring()) {
            isLaserMode.toggle()
        }

        if isLaserMode {
            // Start laser mode
            laserPosition = CGPoint(x: 200, y: 200)
        }

        HapticFeedback.impact(.medium)
        recordSqueezeAction()
    }

    private func toggleDrawingMode() {
        withAnimation(.spring()) {
            isDrawingMode.toggle()
        }

        HapticFeedback.impact(.medium)
        recordSqueezeAction()
    }

    private func showOverview() {
        showingOverview = true
        HapticFeedback.impact(.light)
        recordSqueezeAction()
    }

    private func switchDrawingTool() {
        // Cycle through drawing tools
        HapticFeedback.selection()
        recordSqueezeAction()
    }

    private func undoDrawing() {
        // Undo last drawing action
        HapticFeedback.impact(.light)
        recordSqueezeAction()
    }

    private func togglePresenterMode() {
        // Toggle presenter mode
        HapticFeedback.impact(.medium)
        recordSqueezeAction()
    }

    private func recordSqueezeAction() {
        lastSqueezeAction = Date()
    }
}

// MARK: - Supporting Views

struct SlideOverviewSheet: View {
    let slides: [String]
    @Binding var currentIndex: Int
    let onSlideSelected: (Int) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 16) {
                    ForEach(slides.indices, id: \.self) { index in
                        SlidePreviewCard(
                            slideContent: slides[index],
                            slideNumber: index + 1,
                            isSelected: index == currentIndex,
                            onTap: {
                                onSlideSelected(index)
                            }
                        )
                    }
                }
                .padding()
            }
            .navigationTitle("Slide Overview")
            .navigationBarTitleDisplayMode(.inline)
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

struct SlidePreviewCard: View {
    let slideContent: String
    let slideNumber: Int
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.white)
                    .overlay(
                        VStack {
                            Text("Slide \(slideNumber)")
                                .font(.caption)
                                .fontWeight(.bold)

                            Text(slideContent)
                                .font(.caption2)
                                .lineLimit(3)
                                .multilineTextAlignment(.center)
                        }
                        .padding(8)
                    )
                    .frame(height: 100)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? .blue : .clear, lineWidth: 3)
                    )

                Text("Slide \(slideNumber)")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(isSelected ? .blue : .primary)
            }
        }
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

#Preview {
    EnhancedPresentationView(slides: [
        "Introduction to Apple Pencil Pro",
        "Squeeze Gestures Overview",
        "Drawing and Annotation Features",
        "Navigation Controls",
        "Advanced Presentation Tools",
        "Real-time Collaboration",
        "Conclusion and Q&A"
    ])
}
