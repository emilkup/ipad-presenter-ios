import SwiftUI
import WebKit
import PencilKit
import CoreHaptics
import AVFoundation

struct UltimatePresentationView: View {
    @EnvironmentObject private var state: PresentationState
    @EnvironmentObject var externalDisplayManager: ExternalDisplayManager
    @StateObject private var layoutManager = LayoutManager.shared
    @StateObject private var pencilManager = ApplePencilManager.shared
    @StateObject private var gestureRecognizer = SmartGestureRecognizer()
    @Environment(\.presentationMode) var presentationMode
    let onSave: () -> Void

    // 🎨 UI State
    @State private var showControls = true // Default to true as requested
    @State private var showSlideOverview = false
    @State private var showFeatureHints = true
    @State private var showWelcomeHints = false
    @State private var showQuickNav = false
    @State private var autoHideTimer: Timer?
    @State private var controlsOpacity: Double = 1.0 // Start visible
    @State private var hintsOpacity: Double = 1.0
    @State private var welcomeHintsOpacity: Double = 1.0

    // 🖊️ Apple Pencil Pro Features
    @State private var showLaserPointer = false
    @State private var laserPointerPosition: CGPoint = .zero
    @State private var laserPointerColor: Color = .red
    @State private var laserPointerSize: CGFloat = 20
    @State private var laserPointerStyle: LaserStyle = .dot
    @State private var isDrawingMode = false
    @State private var drawingCanvas = PKCanvasView()
    @State private var drawingTool = PKInkingTool(.pen, color: .red, width: 3)
    @State private var drawingOpacity: Double = 0.8
    @State private var showDrawingPalette = false

    // ✨ Advanced Features
    @State private var showMagnifier = false
    @State private var magnifierPosition: CGPoint = .zero
    @State private var magnificationLevel: CGFloat = 2.0
    @State private var showSpotlight = false
    @State private var spotlightPosition: CGPoint = .zero
    @State private var spotlightSize: CGFloat = 200

    // 🎯 Gesture Recognition
    @State private var lastTapTime = Date()
    @State private var tapCount = 0
    @State private var isZoomed = false
    @State private var zoomScale: CGFloat = 1.0
    @State private var zoomOffset = CGSize.zero

    // 🎵 Audio & Haptics
    @State private var enableSoundEffects = true
    @State private var enableHapticFeedback = true
    @State private var hapticEngine: CHHapticEngine?

    // 📝 Notes and Preferences
    @State private var showNotes = false
    @State private var userPreferences = UserPreferences.shared
    @State private var showLayoutEditor = false

    // 🌈 Beautiful Design Elements
    @State private var backgroundGradient = LinearGradient(
        colors: [.black, Color.black.opacity(0.95), .black],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    enum LaserStyle: String, CaseIterable {
        case dot = "Dot"
        case arrow = "Arrow"
        case circle = "Circle"
        case star = "Star"
        case heart = "Heart"

        var systemImage: String {
            switch self {
            case .dot: return "circle.fill"
            case .arrow: return "arrow.up.right"
            case .circle: return "circle"
            case .star: return "star.fill"
            case .heart: return "heart.fill"
            }
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.width < 600 && geometry.size.height > geometry.size.width
                && layoutManager.usesDefaultLayout
            ZStack {
                backgroundGradient.ignoresSafeArea()

                if state.activePresentation != nil {
                    if compact {
                        phonePresenter(geometry)
                    } else {
                        ForEach(layoutManager.currentLayout) { component in
                            if component.isVisible {
                                view(for: component, in: geometry)
                                    .frame(width: component.frame.denormalize(to: geometry.size).width,
                                           height: component.frame.denormalize(to: geometry.size).height)
                                    .position(x: component.frame.denormalize(to: geometry.size).midX,
                                              y: component.frame.denormalize(to: geometry.size).midY)
                                    .transition(.asymmetric(
                                        insertion: .opacity.combined(with: .scale(scale: 0.8)),
                                        removal: .opacity.combined(with: .scale(scale: 0.8))
                                    ))
                                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: component.frame)
                                    .animation(.easeInOut(duration: 0.3), value: component.isVisible)
                            }
                        }
                    }
                } else {
                    beautifulNoActivePresentationView
                }

                // Overlays that are not part of the customizable layout
                if showSpotlight { spotlightOverlay(geometry: geometry) }
                if isDrawingMode { ultimateDrawingOverlay(geometry: geometry) }
                if showMagnifier { magnifierView(geometry: geometry) }
                if showLaserPointer { ultimateLaserPointerView(geometry: geometry) }
                if showControls && !compact { ultimateControlsOverlay(geometry: geometry) }
                if showFeatureHints && pencilManager.isPencilConnected { applePencilHintsOverlay(geometry: geometry) }
                if showWelcomeHints && !compact { welcomeHintsOverlay(geometry: geometry) }
                if showQuickNav { quickNavigationOverlay(geometry: geometry) }
                if showDrawingPalette && isDrawingMode { drawingToolsPalette(geometry: geometry) }
                if isDrawingMode { drawingModeExitButton(geometry: geometry) }
            }
        }
        .navigationBarHidden(true)
        .statusBarHidden(true)
        .gesture(
            SimultaneousGesture(
                // 🖊️ Pan gesture for Apple Pencil input
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        handleAdvancedPencilInput(value, geometry: UIScreen.main.bounds)
                    }
                    .onEnded { _ in
                        handlePencilInputEnd()
                    },

                // 🔍 Magnification gesture
                MagnificationGesture()
                    .onChanged { value in
                        handleMagnification(value)
                    }
                    .onEnded { _ in
                        handleMagnificationEnd()
                    }
            )
        )
        .onTapGesture { location in
            handleAdvancedTapGesture(at: location)
        }
        .applePencilSupport()
        .onReceive(NotificationCenter.default.publisher(for: .pencilToggleLaser)) { _ in
            toggleLaserPointer()
        }
        .onReceive(NotificationCenter.default.publisher(for: .pencilToggleDrawing)) { _ in
            toggleDrawingMode()
        }
        .onReceive(NotificationCenter.default.publisher(for: .pencilNextSlide)) { _ in
            state.goToNextSlide()
            playHapticFeedback(.medium)
        }
        .onReceive(NotificationCenter.default.publisher(for: .pencilPreviousSlide)) { _ in
            state.goToPreviousSlide()
            playHapticFeedback(.light)
        }
        .onAppear {
            setupAdvancedFeatures()
            // Set up UI based on user preferences
            showWelcomeHints = userPreferences.shouldShowWelcomeHints()
            enableHapticFeedback = userPreferences.enableHapticFeedback
            enableSoundEffects = userPreferences.enableSoundEffects

            // Show controls by default and start auto-hide timer
            showControls = true
            controlsOpacity = 1.0
            startAutoHideTimer()
        }
        .onDisappear {
            cleanupAdvancedFeatures()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
            // Handle keyboard shortcuts
        }
        .background(
            // Hidden view to capture key events
            KeyEventHandlingView { keyCode in
                handleKeyPress(keyCode)
            }
        )
        .sheet(isPresented: $showSlideOverview) {
            SlideOverviewView(onSave: onSave)
                .environmentObject(state)
        }
        .sheet(isPresented: $showLayoutEditor) {
            LayoutCustomizationView()
                .environmentObject(layoutManager)
        }
    }

    // MARK: - Dynamic Component Views
    @ViewBuilder
    private func view(for component: LayoutComponent, in geometry: GeometryProxy) -> some View {
        switch component.componentType {
        case .mainSlide:
            mainSlideView(component: component, geometry: geometry)
        case .nextSlidePreview:
            nextSlidePreview(component: component)
        case .notesPanel:
            notesView(component: component)
        case .timer:
            timerView(component: component)
        case .progressBar:
            progressBarView(component: component)
        case .slideCounter:
            slideCounterView(component: component)
        case .nextButton, .previousButton, .playPauseButton, .jumpToSlideButton, .fullscreenButton:
            navigationButtonView(component: component)
        case .pencilTool, .eraserTool, .highlighterTool, .laserPointer:
            drawingToolView(component: component)
        case .drawingPalette:
            drawingPaletteView(component: component)
        case .zoomControls:
            zoomControlsView(component: component)
        case .pageOverview:
            pageOverviewView(component: component)
        case .bookmarks:
            bookmarksView(component: component)
        case .searchBox:
            searchBoxView(component: component)
        case .menuButton:
            menuButtonView(component: component)
        case .batteryIndicator:
            batteryIndicatorView(component: component)
        case .connectionStatus:
            connectionStatusView(component: component)
        case .speakerNotes:
            speakerNotesView(component: component)
        case .slideNotes:
            slideNotesView(component: component)
        case .audienceView:
            audienceViewView(component: component)
        }
    }

    private func phonePresenter(_ geometry: GeometryProxy) -> some View {
        let width = max(1, geometry.size.width - 32)
        let previewWidth = width * 0.41
        let slide = LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        let preview = LayoutComponent(componentType: .nextSlidePreview, frame: CGRect(
            x: 0, y: 0, width: previewWidth, height: previewWidth * 9 / 16
        ))
        return VStack(spacing: 12) {
            HStack {
                Button("Done", action: endPresentation)
                Spacer()
                Text("Slide \(state.currentSlideIndex + 1) of \(state.activePresentation?.slides.count ?? 0)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Draw", systemImage: "pencil.tip") { toggleDrawingMode() }
                    .labelStyle(.iconOnly)
            }
            .frame(height: 44)
            GeometryReader { frame in
                mainSlideView(component: slide, geometry: frame)
            }
            .frame(height: width * 9 / 16)
            HStack {
                nextSlidePreview(component: preview)
                    .frame(width: previewWidth + 16, height: previewWidth * 9 / 16 + 16)
                Spacer()
                Button("Previous", systemImage: "chevron.left", action: state.goToPreviousSlide)
                    .disabled(state.currentSlideIndex == 0)
                Button("Next", systemImage: "chevron.right", action: state.goToNextSlide)
                    .disabled(state.nextSlide == nil)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .labelStyle(.iconOnly)
            notesView(component: slide)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .preferredColorScheme(.dark)
    }

    private func mainSlideView(component: LayoutComponent, geometry: GeometryProxy) -> some View {
        let slideSize = aspectFit(aspectRatio: 16/9, boundingSize: component.frame.denormalize(to: geometry.size).size)

        return ZStack {
            if let currentSlide = state.currentSlide {
                EnhancedSlideView(
                    htmlContent: currentSlide.content,
                    isPreview: false,
                    isExternalDisplay: false,
                    availableSize: slideSize,
                    backgroundColor: .white,
                    allowsZoom: false,
                    allowsScrolling: false
                )
                .frame(width: slideSize.width, height: slideSize.height)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .white.opacity(0.15), radius: 25, x: 0, y: 12)
            }
        }
    }

    private func nextSlidePreview(component: LayoutComponent) -> some View {
        VStack {
            if let nextSlide = state.nextSlide {
                EnhancedSlideView(
                    htmlContent: nextSlide.content,
                    isPreview: true,
                    isExternalDisplay: false,
                    availableSize: component.frame.size,
                    backgroundColor: .white,
                    allowsZoom: false,
                    allowsScrolling: false
                )
            } else {
                VStack {
                    Text("End of Presentation")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            }
        }
        .padding(8)
        .background(Color.black.opacity(0.3))
        .cornerRadius(12)
    }

    private func notesView(component: LayoutComponent) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Notes header
            HStack {
                Image(systemName: "note.text")
                    .foregroundColor(.blue)
                Text("Notes")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                Spacer()
                Text("Slide \(state.currentSlideIndex + 1)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }

            // Editable notes area
            if let currentSlide = state.currentSlide {
                EditableNotesView(slide: currentSlide) { updatedNotes in
                    // Update the slide notes
                    state.updateCurrentSlideNotes(updatedNotes)
                }
            } else {
                Text("No slide selected")
                    .foregroundColor(.white.opacity(0.7))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.2), radius: 8)
    }

    private func timerView(component: LayoutComponent) -> some View {
        Text(Date(), style: .time)
            .font(.system(.largeTitle, design: .monospaced))
            .foregroundColor(.white)
            .padding(8)
            .background(Color.black.opacity(0.3))
            .cornerRadius(12)
    }

    private func progressBarView(component: LayoutComponent) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Rectangle()
                    .foregroundColor(.gray.opacity(0.5))
                Rectangle()
                    .foregroundColor(.blue)
                    .frame(width: geometry.size.width * CGFloat(state.currentSlideIndex + 1) / CGFloat(state.activePresentation?.slides.count ?? 1))
            }
        }
        .cornerRadius(component.frame.height / 2)
    }

    private func slideCounterView(component: LayoutComponent) -> some View {
        Text("\(state.currentSlideIndex + 1) / \(state.activePresentation?.slides.count ?? 0)")
            .font(.title2)
            .foregroundColor(.white)
            .padding(8)
            .background(Color.black.opacity(0.3))
            .cornerRadius(12)
    }

    // MARK: - Navigation Button Views
    private func navigationButtonView(component: LayoutComponent) -> some View {
        Button(action: { handleNavigationAction(component.componentType) }) {
            Image(systemName: component.componentType.systemImage)
                .font(.title2)
                .foregroundColor(.white)
                .padding(12)
                .background(.ultraThinMaterial, in: Circle())
        }
    }

    private func drawingToolView(component: LayoutComponent) -> some View {
        Button(action: { handleDrawingToolAction(component.componentType) }) {
            Image(systemName: component.componentType.systemImage)
                .font(.title3)
                .foregroundColor(.white)
                .padding(8)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private func drawingPaletteView(component: LayoutComponent) -> some View {
        VStack(spacing: 4) {
            ForEach(0..<3) { _ in
                RoundedRectangle(cornerRadius: 2)
                    .fill(.white.opacity(0.6))
                    .frame(height: 4)
            }
        }
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func zoomControlsView(component: LayoutComponent) -> some View {
        VStack(spacing: 8) {
            Button(action: {}) {
                Image(systemName: "plus.magnifyingglass")
                    .font(.caption)
                    .foregroundColor(.white)
            }
            Button(action: {}) {
                Image(systemName: "minus.magnifyingglass")
                    .font(.caption)
                    .foregroundColor(.white)
            }
        }
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func pageOverviewView(component: LayoutComponent) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 2) {
            ForEach(0..<4) { _ in
                RoundedRectangle(cornerRadius: 2)
                    .fill(.white.opacity(0.6))
                    .aspectRatio(16/9, contentMode: .fit)
            }
        }
        .padding(4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private func bookmarksView(component: LayoutComponent) -> some View {
        VStack(spacing: 2) {
            ForEach(0..<3) { _ in
                HStack {
                    Circle()
                        .fill(.white.opacity(0.6))
                        .frame(width: 4, height: 4)
                    RoundedRectangle(cornerRadius: 1)
                        .fill(.white.opacity(0.4))
                        .frame(height: 2)
                }
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private func searchBoxView(component: LayoutComponent) -> some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
            Text("Search...")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func menuButtonView(component: LayoutComponent) -> some View {
        Button(action: {}) {
            Image(systemName: "line.3.horizontal")
                .font(.title3)
                .foregroundColor(.white)
                .padding(8)
                .background(.ultraThinMaterial, in: Circle())
        }
    }

    private func batteryIndicatorView(component: LayoutComponent) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "battery.100")
                .font(.caption)
                .foregroundColor(.green)
            Text("85%")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private func connectionStatusView(component: LayoutComponent) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(.green)
                .frame(width: 6, height: 6)
            Text("Connected")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private func speakerNotesView(component: LayoutComponent) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Speaker Notes")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            ForEach(0..<3) { _ in
                RoundedRectangle(cornerRadius: 1)
                    .fill(.white.opacity(0.4))
                    .frame(height: 2)
            }
        }
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func slideNotesView(component: LayoutComponent) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Slide Notes")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            ForEach(0..<2) { _ in
                RoundedRectangle(cornerRadius: 1)
                    .fill(.white.opacity(0.4))
                    .frame(height: 2)
            }
        }
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func audienceViewView(component: LayoutComponent) -> some View {
        VStack(spacing: 4) {
            Image(systemName: "eye")
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
            Text("Audience")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Action Handlers
    private func handleNavigationAction(_ componentType: ComponentType) {
        switch componentType {
        case .nextButton:
            state.goToNextSlide()
        case .previousButton:
            state.goToPreviousSlide()
        case .playPauseButton:
            togglePresentation()
        case .jumpToSlideButton:
            // Handle jump to slide
            break
        case .fullscreenButton:
            // Handle fullscreen
            break
        default:
            break
        }
    }

    private func handleDrawingToolAction(_ componentType: ComponentType) {
        switch componentType {
        case .pencilTool:
            toggleDrawingMode()
        case .eraserTool:
            // Switch to eraser
            break
        case .highlighterTool:
            // Switch to highlighter
            break
        case .laserPointer:
            toggleLaser()
        default:
            break
        }
    }

    func aspectFit(aspectRatio: CGFloat, boundingSize: CGSize) -> CGSize {
        let widthRatio = boundingSize.width / aspectRatio
        let heightRatio = boundingSize.height

        var newSize = boundingSize
        if widthRatio > heightRatio {
            newSize.width = heightRatio * aspectRatio
        } else {
            newSize.height = widthRatio
        }
        return newSize
    }

    // MARK: - 🌟 Beautiful No Active Presentation View
    private var beautifulNoActivePresentationView: some View {
        VStack(spacing: 32) {
            // Animated icon
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 120, height: 120)
                    .shadow(color: .blue.opacity(0.3), radius: 20)

                Image(systemName: "presentation.person")
                    .font(.system(size: 60, weight: .light))
                    .foregroundStyle(.white)
            }

            VStack(spacing: 16) {
                Text("No Active Presentation")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .foregroundStyle(.white)

                Text("Select a presentation to begin your ultimate presenting experience")
                    .font(.system(.title3, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Button(action: { endPresentation() }) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.left")
                        .font(.title3)
                    Text("Go Back")
                        .font(.system(.title3, design: .rounded, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 16)
                .background(.blue.opacity(0.8), in: Capsule())
                .shadow(color: .blue.opacity(0.4), radius: 10)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - 🎯 Ultimate Laser Pointer View
    private func ultimateLaserPointerView(geometry: GeometryProxy) -> some View {
        ZStack {
            // Beautiful laser pointer with enhanced visuals
            Group {
                switch laserPointerStyle {
                case .dot:
                    ZStack {
                        Circle()
                            .fill(laserPointerColor)
                            .frame(width: laserPointerSize, height: laserPointerSize)

                        Circle()
                            .stroke(laserPointerColor.opacity(0.5), lineWidth: 2)
                            .frame(width: laserPointerSize * 1.5, height: laserPointerSize * 1.5)
                    }

                case .arrow:
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: laserPointerSize, weight: .bold))
                        .foregroundStyle(laserPointerColor)
                        .shadow(color: laserPointerColor, radius: 8)

                case .circle:
                    ZStack {
                        Circle()
                            .stroke(laserPointerColor, lineWidth: 3)
                            .frame(width: laserPointerSize, height: laserPointerSize)

                        Circle()
                            .stroke(laserPointerColor.opacity(0.3), lineWidth: 1)
                            .frame(width: laserPointerSize * 1.3, height: laserPointerSize * 1.3)
                    }

                case .star:
                    Image(systemName: "star.fill")
                        .font(.system(size: laserPointerSize, weight: .bold))
                        .foregroundStyle(laserPointerColor)
                        .shadow(color: laserPointerColor, radius: 10)

                case .heart:
                    Image(systemName: "heart.fill")
                        .font(.system(size: laserPointerSize, weight: .bold))
                        .foregroundStyle(laserPointerColor)
                        .shadow(color: laserPointerColor, radius: 8)
                }
            }
            .position(laserPointerPosition)
            .animation(.easeOut(duration: 0.1), value: laserPointerPosition)
        }
    }

    // MARK: - 🖊️ Ultimate Drawing Overlay
    private func ultimateDrawingOverlay(geometry: GeometryProxy) -> some View {
        ZStack {
            Color.clear

            ResponsivePencilKitCanvasView(
                canvasView: $drawingCanvas,
                tool: $drawingTool,
                isDrawingMode: $isDrawingMode
            )
            .opacity(drawingOpacity)
            .allowsHitTesting(isDrawingMode)
        }
    }

    // MARK: - 🔍 Magnifier View
    private func magnifierView(geometry: GeometryProxy) -> some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 150, height: 150)
                .overlay(
                    Circle()
                        .stroke(.white.opacity(0.3), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.3), radius: 15)

            VStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.title)
                    .foregroundStyle(.white)

                Text("\(String(format: "%.1fx", magnificationLevel))")
                    .font(.system(.caption, design: .monospaced, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .position(magnifierPosition)
        .scaleEffect(1.1)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: magnifierPosition)
    }

    // MARK: - 🎯 Spotlight Overlay
    private func spotlightOverlay(geometry: GeometryProxy) -> some View {
        ZStack {
            // Dark overlay
            Color.black.opacity(0.8)
                .ignoresSafeArea()

            // Spotlight circle with beautiful gradient
            Circle()
                .frame(width: spotlightSize, height: spotlightSize)
                .position(spotlightPosition)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
    }

    // MARK: - 🎮 Enhanced Controls Overlay with Better Discoverability
    private func ultimateControlsOverlay(geometry: GeometryProxy) -> some View {
        VStack {
            Spacer()

            VStack(spacing: 16) {
                // Quick gesture hint when controls are shown
                if controlsOpacity > 0.5 {
                    HStack(spacing: 16) {
                        // Tap hint
                        HStack(spacing: 8) {
                            Image(systemName: "hand.tap.fill")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.6))
                            Text("Tap to hide")
                                .font(.system(.caption2, design: .rounded))
                                .foregroundStyle(.white.opacity(0.6))
                        }

                        if pencilManager.isPencilConnected {
                            // Apple Pencil hint
                            HStack(spacing: 8) {
                                Image(systemName: "pencil.tip.crop.circle")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.6))
                                Text(pencilManager.isPencilProConnected ? "Squeeze for quick actions" : "Double-tap to advance")
                                    .font(.system(.caption2, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.3), in: Capsule())
                    .transition(.opacity.combined(with: .scale))
                }

                // Main control groups
                HStack(spacing: 24) {
                    Spacer()

                    // 🎯 Navigation controls with slide indicators
                    VStack(spacing: 12) {
                        // Slide progress indicator
                        if let presentation = state.activePresentation {
                            HStack(spacing: 4) {
                                ForEach(0..<min(presentation.slides.count, 10), id: \.self) { index in
                                    Circle()
                                        .fill(index == state.currentSlideIndex ? .blue : .white.opacity(0.3))
                                        .frame(width: 6, height: 6)
                                        .scaleEffect(index == state.currentSlideIndex ? 1.2 : 1.0)
                                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: state.currentSlideIndex)
                                }

                                if presentation.slides.count > 10 {
                                    Text("...")
                                        .font(.caption2)
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                            }
                        }

                        HStack(spacing: 20) {
                            UltimateControlButton(
                                systemName: "chevron.left.2",
                                label: "Previous",
                                isEnabled: state.currentSlideIndex > 0,
                                color: .blue,
                                action: {
                                    playHapticFeedback(.light)
                                    state.goToPreviousSlide()
                                }
                            )

                            UltimateControlButton(
                                systemName: "chevron.right.2",
                                label: "Next",
                                isEnabled: state.currentSlideIndex < (state.activePresentation?.slides.count ?? 0) - 1,
                                color: .green,
                                isPrimary: true,
                                action: {
                                    playHapticFeedback(.medium)
                                    state.goToNextSlide()
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: .black.opacity(0.2), radius: 10)

                    Spacer()

                    // 🖊️ Apple Pencil tools with status indicators
                    VStack(spacing: 12) {
                        // Tool status indicator
                        HStack(spacing: 8) {
                            if showLaserPointer {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(.red)
                                        .frame(width: 6, height: 6)
                                    Text("Laser")
                                        .font(.system(.caption2, design: .rounded))
                                        .foregroundStyle(.red)
                                }
                            }

                            if isDrawingMode {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(.orange)
                                        .frame(width: 6, height: 6)
                                    Text("Drawing")
                                        .font(.system(.caption2, design: .rounded))
                                        .foregroundStyle(.orange)
                                }
                            }

                            if showMagnifier {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(.purple)
                                        .frame(width: 6, height: 6)
                                    Text("Zoom")
                                        .font(.system(.caption2, design: .rounded))
                                        .foregroundStyle(.purple)
                                }
                            }
                        }
                        .opacity(showLaserPointer || isDrawingMode || showMagnifier ? 1.0 : 0.0)
                        .animation(.easeInOut(duration: 0.2), value: showLaserPointer || isDrawingMode || showMagnifier)

                        HStack(spacing: 16) {
                            UltimateControlButton(
                                systemName: showLaserPointer ? "target.fill" : "target",
                                label: "Laser",
                                isEnabled: true,
                                color: .red,
                                isActive: showLaserPointer,
                                action: { toggleLaserPointer() }
                            )

                            UltimateControlButton(
                                systemName: isDrawingMode ? "pencil.tip.crop.circle.fill" : "pencil.tip.crop.circle",
                                label: "Draw",
                                isEnabled: true,
                                color: .orange,
                                isActive: isDrawingMode,
                                action: { toggleDrawingMode() }
                            )

                            UltimateControlButton(
                                systemName: showMagnifier ? "magnifyingglass.circle.fill" : "magnifyingglass.circle",
                                label: "Zoom",
                                isEnabled: true,
                                color: .purple,
                                isActive: showMagnifier,
                                action: { toggleMagnifier() }
                            )

                            UltimateControlButton(
                                systemName: showSpotlight ? "flashlight.on.fill" : "flashlight.off.fill",
                                label: "Spotlight",
                                isEnabled: true,
                                color: .yellow,
                                isActive: showSpotlight,
                                action: { toggleSpotlight() }
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: .black.opacity(0.2), radius: 10)

                    Spacer()

                    // 🎛️ Additional controls with enhanced indicators
                    VStack(spacing: 12) {
                        // Connection status
                        HStack(spacing: 8) {
                            if externalDisplayManager.isExternalDisplayConnected {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(externalDisplayManager.isShowingWindow ? .green : .orange)
                                        .frame(width: 6, height: 6)
                                    Text(externalDisplayManager.isShowingWindow ? "External On" : "External Off")
                                        .font(.system(.caption2, design: .rounded))
                                        .foregroundStyle(externalDisplayManager.isShowingWindow ? .green : .orange)
                                }
                            }

                            if showNotes {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(.mint)
                                        .frame(width: 6, height: 6)
                                    Text("Notes")
                                        .font(.system(.caption2, design: .rounded))
                                        .foregroundStyle(.mint)
                                }
                            }
                        }
                        .opacity(externalDisplayManager.isShowingWindow || showNotes ? 1.0 : 0.0)
                        .animation(.easeInOut(duration: 0.2), value: externalDisplayManager.isShowingWindow || showNotes)

                        HStack(spacing: 16) {
                            UltimateControlButton(
                                systemName: "list.number",
                                label: "Overview",
                                isEnabled: true,
                                color: .cyan,
                                action: { showSlideOverview = true }
                            )

                            UltimateControlButton(
                                systemName: "arrow.triangle.branch",
                                label: "Jump",
                                isEnabled: true,
                                color: .purple,
                                action: { showQuickNavigation() }
                            )
                            .keyboardShortcut("j", modifiers: [])
                            .help("Quick slide navigation (J)")

                            UltimateControlButton(
                                systemName: "rectangle.3.group",
                                label: "Layout",
                                isEnabled: true,
                                color: .teal,
                                action: { showLayoutEditor = true }
                            )

                            UltimateControlButton(
                                systemName: showNotes ? "note.text.fill" : "note.text",
                                label: "Notes",
                                isEnabled: true,
                                color: .mint,
                                isActive: showNotes,
                                action: { toggleNotes() }
                            )

                            UltimateControlButton(
                                systemName: externalDisplayManager.isShowingWindow ? "tv.fill" : "tv",
                                label: "External",
                                isEnabled: externalDisplayManager.isExternalDisplayConnected,
                                color: .indigo,
                                isActive: externalDisplayManager.isShowingWindow,
                                action: { externalDisplayManager.toggleWindow() }
                            )

                            UltimateControlButton(
                                systemName: "xmark",
                                label: "Exit",
                                isEnabled: true,
                                color: .red,
                                action: { endPresentation() }
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: .black.opacity(0.2), radius: 10)

                    Spacer()
                }
            }
            .padding(.bottom, 50)
        }
    }



    // MARK: - 🚪 Drawing Mode Exit Button
    private func drawingModeExitButton(geometry: GeometryProxy) -> some View {
        VStack {
            HStack {
                Spacer()

                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isDrawingMode = false
                        showDrawingPalette = false
                    }
                    playHapticFeedback(.medium)
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "xmark")
                            .font(.title3)
                            .fontWeight(.semibold)
                        Text("Exit Drawing")
                            .font(.system(.body, design: .rounded, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.red.opacity(0.9), in: Capsule())
                    .shadow(color: .red.opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.top, 60) // Below status bar

            Spacer()
        }
    }

    // MARK: - 🎨 Enhanced Drawing Tools Palette
    private func drawingToolsPalette(geometry: GeometryProxy) -> some View {
        VStack(spacing: 16) {
            // Tool type selector
            HStack(spacing: 16) {
                ForEach([PKInkingTool.InkType.pen, .pencil, .marker], id: \.self) { inkType in
                    Button(action: {
                        drawingTool = PKInkingTool(inkType, color: drawingTool.color, width: drawingTool.width)
                        playHapticFeedback(.light)
                    }) {
                        VStack(spacing: 4) {
                            Image(systemName: toolIcon(for: inkType))
                                .font(.title3)
                                .foregroundStyle(drawingTool.inkType == inkType ? .blue : .white.opacity(0.7))
                            Text(toolName(for: inkType))
                                .font(.system(.caption2, design: .rounded, weight: .medium))
                                .foregroundStyle(drawingTool.inkType == inkType ? .blue : .white.opacity(0.7))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            drawingTool.inkType == inkType ?
                            Color.blue.opacity(0.2) : Color.white.opacity(0.1),
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                    }
                }

                Divider()
                    .frame(height: 40)
                    .background(.white.opacity(0.3))

                // Eraser tool
                Button(action: {
                    if drawingCanvas.tool is PKEraserTool {
                        drawingCanvas.tool = drawingTool
                    } else {
                        drawingCanvas.tool = PKEraserTool(.bitmap)
                    }
                    playHapticFeedback(.medium)
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: "eraser.fill")
                            .font(.title3)
                            .foregroundStyle(drawingCanvas.tool is PKEraserTool ? .orange : .white.opacity(0.7))
                        Text("Eraser")
                            .font(.system(.caption2, design: .rounded, weight: .medium))
                            .foregroundStyle(drawingCanvas.tool is PKEraserTool ? .orange : .white.opacity(0.7))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        drawingCanvas.tool is PKEraserTool ?
                        Color.orange.opacity(0.2) : Color.white.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 12)
                    )
                }
            }

            // Main tools row
            HStack(spacing: 20) {
                // Enhanced color picker with better organization
                VStack(spacing: 8) {
                    Text("Colors")
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                        .foregroundStyle(.white)

                    HStack(spacing: 10) {
                        // Primary colors
                        ForEach([Color.red, .blue, .green, .yellow], id: \.self) { color in
                            colorButton(color: color, isSelected: drawingTool.color == UIColor(color))
                        }
                    }

                    HStack(spacing: 10) {
                        // Secondary colors
                        ForEach([Color.purple, .orange, .white, .black], id: \.self) { color in
                            colorButton(color: color, isSelected: drawingTool.color == UIColor(color))
                        }
                    }
                }

                Divider()
                    .frame(height: 60)
                    .background(.white.opacity(0.3))

                // Enhanced brush size with visual preview
                VStack(spacing: 8) {
                    Text("Size")
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                        .foregroundStyle(.white)

                    // Size preview
                    Circle()
                        .fill(Color(drawingTool.color))
                        .frame(width: max(8, min(drawingTool.width, 24)), height: max(8, min(drawingTool.width, 24)))
                        .overlay(
                            Circle()
                                .stroke(.white.opacity(0.5), lineWidth: 1)
                        )

                    Slider(value: Binding(
                        get: { Double(drawingTool.width) },
                        set: {
                            drawingTool = PKInkingTool(drawingTool.inkType, color: drawingTool.color, width: CGFloat($0))
                            playHapticFeedback(.light)
                        }
                    ), in: 1...20, step: 1)
                    .frame(width: 100)
                    .accentColor(.blue)

                    Text("\(Int(drawingTool.width))px")
                        .font(.system(.caption2, design: .monospaced, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                }

                Divider()
                    .frame(height: 60)
                    .background(.white.opacity(0.3))

                // Quick actions
                VStack(spacing: 8) {
                    // Undo button
                    Button(action: {
                        drawingCanvas.undoManager?.undo()
                        playHapticFeedback(.light)
                    }) {
                        VStack(spacing: 4) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.title3)
                                .foregroundStyle(.blue)
                            Text("Undo")
                                .font(.system(.caption2, design: .rounded))
                                .foregroundStyle(.blue)
                        }
                    }
                    .disabled(!(drawingCanvas.undoManager?.canUndo ?? false))

                    // Clear drawing
                    Button(action: {
                        drawingCanvas.drawing = PKDrawing()
                        playHapticFeedback(.medium)
                    }) {
                        VStack(spacing: 4) {
                            Image(systemName: "trash.fill")
                                .font(.title3)
                                .foregroundStyle(.red)
                            Text("Clear")
                                .font(.system(.caption2, design: .rounded))
                                .foregroundStyle(.red)
                        }
                    }
                    .disabled(drawingCanvas.drawing.strokes.isEmpty)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 20)
        .position(x: geometry.size.width / 2, y: geometry.size.height - 160)
    }

    // MARK: - Helper Functions for Drawing Tools
    private func colorButton(color: Color, isSelected: Bool) -> some View {
        Circle()
            .fill(color)
            .frame(width: 28, height: 28)
            .overlay(
                Circle()
                    .stroke(.white, lineWidth: isSelected ? 3 : 1)
            )
            .shadow(color: color.opacity(0.5), radius: isSelected ? 6 : 2)
            .scaleEffect(isSelected ? 1.2 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
            .onTapGesture {
                drawingTool = PKInkingTool(drawingTool.inkType, color: UIColor(color), width: drawingTool.width)
                playHapticFeedback(.light)
            }
    }

    private func toolIcon(for inkType: PKInkingTool.InkType) -> String {
        switch inkType {
        case .pen: return "pencil.tip"
        case .pencil: return "pencil"
        case .marker: return "highlighter"
        case .monoline: return "pencil.line"
        case .fountainPen: return "pencil.tip.crop.circle"
        case .watercolor: return "paintbrush"
        case .crayon: return "paintbrush.pointed"
        default: return "pencil.tip"
        }
    }

    private func toolName(for inkType: PKInkingTool.InkType) -> String {
        switch inkType {
        case .pen: return "Pen"
        case .pencil: return "Pencil"
        case .marker: return "Marker"
        case .monoline: return "Monoline"
        case .fountainPen: return "Fountain Pen"
        case .watercolor: return "Watercolor"
        case .crayon: return "Crayon"
        default: return "Pen"
        }
    }

    // MARK: - 🎯 Quick Navigation Overlay
    private func quickNavigationOverlay(geometry: GeometryProxy) -> some View {
        ZStack {
            // Dark background
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showQuickNav = false
                    }
                }

            VStack(spacing: 20) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Quick Navigation")
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .foregroundStyle(.white)

                        if let presentation = state.activePresentation {
                            Text("\(presentation.slides.count) slides • Currently on slide \(state.currentSlideIndex + 1)")
                                .font(.system(.caption, design: .rounded))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }

                    Spacer()

                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            showQuickNav = false
                        }
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }

                // Quick jump buttons
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        // Jump to first
                        quickJumpButton(
                            title: "First",
                            subtitle: "Slide 1",
                            systemImage: "chevron.left.to.line",
                            isEnabled: state.currentSlideIndex > 0,
                            action: {
                                state.goToFirst()
                                showQuickNav = false
                            }
                        )

                        // Jump back 5
                        quickJumpButton(
                            title: "Back 5",
                            subtitle: "Slide \(max(1, state.currentSlideIndex - 4))",
                            systemImage: "chevron.left.2",
                            isEnabled: state.currentSlideIndex > 4,
                            action: {
                                state.skipBackward(by: 5)
                                showQuickNav = false
                            }
                        )

                        // Jump forward 5
                        quickJumpButton(
                            title: "Forward 5",
                            subtitle: "Slide \(min((state.activePresentation?.slides.count ?? 0), state.currentSlideIndex + 6))",
                            systemImage: "chevron.right.2",
                            isEnabled: state.currentSlideIndex < (state.activePresentation?.slides.count ?? 0) - 5,
                            action: {
                                state.skipForward(by: 5)
                                showQuickNav = false
                            }
                        )

                        // Jump to last
                        quickJumpButton(
                            title: "Last",
                            subtitle: "Slide \(state.activePresentation?.slides.count ?? 0)",
                            systemImage: "chevron.right.to.line",
                            isEnabled: state.currentSlideIndex < (state.activePresentation?.slides.count ?? 0) - 1,
                            action: {
                                state.goToLast()
                                showQuickNav = false
                            }
                        )
                    }
                    .padding(.horizontal, 24)
                }

                // Slide grid for direct selection
                if let presentation = state.activePresentation {
                    VStack(spacing: 16) {
                        Text("Jump to specific slide:")
                            .font(.system(.headline, design: .rounded, weight: .semibold))
                            .foregroundStyle(.white)

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                            ForEach(0..<min(presentation.slides.count, 20), id: \.self) { index in
                                Button(action: {
                                    state.goToSlide(index)
                                    showQuickNav = false
                                    playHapticFeedback(.light)
                                }) {
                                    VStack(spacing: 6) {
                                        Text("\(index + 1)")
                                            .font(.system(.title3, design: .rounded, weight: .bold))
                                            .foregroundStyle(index == state.currentSlideIndex ? .blue : .white)

                                        Text("Slide")
                                            .font(.system(.caption2, design: .rounded))
                                            .foregroundStyle(index == state.currentSlideIndex ? .blue : .white.opacity(0.7))
                                    }
                                    .frame(width: 50, height: 50)
                                    .background(
                                        index == state.currentSlideIndex ?
                                        Color.blue.opacity(0.2) : Color.white.opacity(0.1),
                                        in: RoundedRectangle(cornerRadius: 12)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(index == state.currentSlideIndex ? .blue : .clear, lineWidth: 2)
                                    )
                                }
                                .scaleEffect(index == state.currentSlideIndex ? 1.1 : 1.0)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: state.currentSlideIndex)
                            }

                            if presentation.slides.count > 20 {
                                Button(action: {
                                    showSlideOverview = true
                                    showQuickNav = false
                                }) {
                                    VStack(spacing: 6) {
                                        Image(systemName: "ellipsis")
                                            .font(.title3)
                                            .foregroundStyle(.white.opacity(0.7))

                                        Text("More")
                                            .font(.system(.caption2, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.7))
                                    }
                                    .frame(width: 50, height: 50)
                                    .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                                }
                            }
                        }
                    }
                }
            }
            .padding(24)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.3), radius: 20)
            .padding(.horizontal, 40)
        }
        .transition(.asymmetric(
            insertion: .opacity.combined(with: .scale(scale: 0.9)),
            removal: .opacity.combined(with: .scale(scale: 0.9))
        ))
    }

    // MARK: - 🚀 Quick Jump Button Helper
    private func quickJumpButton(
        title: String,
        subtitle: String,
        systemImage: String,
        isEnabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.title2)
                    .foregroundStyle(isEnabled ? .blue : .white.opacity(0.3))

                VStack(spacing: 2) {
                    Text(title)
                        .font(.system(.caption, design: .rounded, weight: .semibold))
                        .foregroundStyle(isEnabled ? .white : .white.opacity(0.3))

                    Text(subtitle)
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(isEnabled ? .white.opacity(0.7) : .white.opacity(0.2))
                }
            }
            .frame(width: 80, height: 80)
            .background(
                isEnabled ? Color.white.opacity(0.1) : Color.white.opacity(0.05),
                in: RoundedRectangle(cornerRadius: 16)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isEnabled ? .white.opacity(0.2) : .clear, lineWidth: 1)
            )
        }
        .disabled(!isEnabled)
        .scaleEffect(isEnabled ? 1.0 : 0.95)
    }



    // MARK: - 💡 Apple Pencil Hints Overlay
    private func applePencilHintsOverlay(geometry: GeometryProxy) -> some View {
        VStack {
            HStack {
                VStack(alignment: .leading, spacing: 12) {
                    // Apple Pencil status indicator with model detection
                    HStack(spacing: 8) {
                        Image(systemName: pencilManager.pencilModel.systemImage)
                            .font(.title3)
                            .foregroundStyle(pencilManager.isPencilConnected ? .green : .orange)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(pencilManager.pencilModel.rawValue)
                                .font(.system(.caption, design: .rounded, weight: .semibold))
                                .foregroundStyle(.white)

                            if pencilManager.pencilModel.supportsSqueeze {
                                Text("Squeeze to \(pencilManager.squeezeAction.rawValue.lowercased())")
                                    .font(.system(.caption2, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.7))
                            } else if pencilManager.pencilModel.supportsDoubleTap {
                                Text("Double-tap to advance")
                                    .font(.system(.caption2, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.7))
                            } else {
                                Text("Touch to interact")
                                    .font(.system(.caption2, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.7))
                            }

                            // Battery level display
                            if pencilManager.isPencilConnected && pencilManager.pencilBatteryLevel > 0 {
                                HStack(spacing: 4) {
                                    Image(systemName: "battery.75")
                                        .font(.caption2)
                                    Text("\(Int(pencilManager.pencilBatteryLevel * 100))%")
                                        .font(.system(.caption2, design: .monospaced))
                                }
                                .foregroundStyle(.white.opacity(0.6))
                            }
                        }

                        Spacer()

                        // Dismiss button
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                showFeatureHints = false
                            }
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }

                    // Quick action hints
                    if pencilManager.isPencilConnected {
                        HStack(spacing: 16) {
                            quickActionHint(
                                icon: "target.fill",
                                text: "Laser",
                                isActive: showLaserPointer,
                                action: { toggleLaserPointer() }
                            )

                            quickActionHint(
                                icon: "pencil.tip.crop.circle.fill",
                                text: "Draw",
                                isActive: isDrawingMode,
                                action: { toggleDrawingMode() }
                            )

                            quickActionHint(
                                icon: "note.text.fill",
                                text: "Notes",
                                isActive: showNotes,
                                action: { toggleNotes() }
                            )
                        }
                    }
                }

                Spacer()
            }
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.3), radius: 15)
            .padding(.horizontal, 24)
            .padding(.top, 24)

            Spacer()
        }
        .onAppear {
            // Auto-hide hints after 10 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    hintsOpacity = 0.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showFeatureHints = false
                }
            }
        }
    }

    // MARK: - 🚀 Welcome Hints Overlay for First-Time Users
    private func welcomeHintsOverlay(geometry: GeometryProxy) -> some View {
        VStack {
            HStack {
                Spacer()
                VStack(alignment: .trailing, spacing: 16) {
                    // Main welcome message
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: "hand.wave.fill")
                                .font(.title2)
                                .foregroundStyle(.blue)

                            Text("Welcome to Enhanced Presentation Mode!")
                                .font(.system(.headline, design: .rounded, weight: .bold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            featureHintRow(icon: "hand.tap.fill", text: "Tap anywhere to show/hide controls")
                            featureHintRow(icon: "arrow.right.circle.fill", text: "Next slide preview is always visible")
                            featureHintRow(icon: "note.text.fill", text: "Access notes with the Notes button")

                            if pencilManager.isPencilConnected {
                                featureHintRow(icon: "pencil.tip.crop.circle.fill", text: "Use Apple Pencil for laser pointer & drawing")
                                if pencilManager.isPencilProConnected {
                                    featureHintRow(icon: "hand.point.up.left.fill", text: "Squeeze Apple Pencil Pro for quick actions")
                                }
                            }
                        }

                        // Quick action buttons
                        HStack(spacing: 12) {
                            Button(action: {
                                showControls = true
                                controlsOpacity = 1.0
                                userPreferences.markWelcomeHintsSeen()
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    welcomeHintsOpacity = 0.0
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    showWelcomeHints = false
                                }
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "gamecontroller.fill")
                                        .font(.caption)
                                    Text("Show Controls")
                                        .font(.system(.caption, design: .rounded, weight: .medium))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.blue.opacity(0.8), in: Capsule())
                            }

                            Button(action: {
                                userPreferences.markWelcomeHintsSeen()
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    welcomeHintsOpacity = 0.0
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    showWelcomeHints = false
                                }
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "xmark")
                                        .font(.caption)
                                    Text("Got it")
                                        .font(.system(.caption, design: .rounded, weight: .medium))
                                }
                                .foregroundStyle(.white.opacity(0.7))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.white.opacity(0.2), in: Capsule())
                            }
                        }
                    }
                    .padding(20)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: .black.opacity(0.3), radius: 20)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 80)

            Spacer()
        }
        .onAppear {
            // Auto-hide welcome hints after 15 seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
                withAnimation(.easeInOut(duration: 0.5)) {
                    welcomeHintsOpacity = 0.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showWelcomeHints = false
                }
            }
        }
    }

    // MARK: - 📝 Feature Hint Row Helper
    private func featureHintRow(icon: String, text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.blue.opacity(0.8))
                .frame(width: 16)

            Text(text)
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(.white.opacity(0.8))
        }
    }
    private func quickActionHint(icon: String, text: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(isActive ? .white : .white.opacity(0.7))
                Text(text)
                    .font(.system(.caption2, design: .rounded, weight: .medium))
                    .foregroundStyle(isActive ? .white : .white.opacity(0.7))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                isActive ? Color.blue.opacity(0.8) : Color.white.opacity(0.2),
                in: Capsule()
            )
        }
        .scaleEffect(isActive ? 1.05 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isActive)
    }


    // MARK: - 🎯 Advanced Gesture Handling
    private func handleAdvancedPencilInput(_ value: DragGesture.Value, geometry: CGRect) {
        // Enhanced pencil detection - notify manager about any touch input
        // This helps with connection detection
        pencilManager.handlePencilTouch()

        if showLaserPointer {
            laserPointerPosition = value.location
            playHapticFeedback(.light)
        }

        if showMagnifier {
            magnifierPosition = value.location
        }

        if showSpotlight {
            spotlightPosition = value.location
        }
    }

    private func handlePencilInputEnd() {
        // Handle end of pencil input
    }

    private func handleMagnification(_ value: CGFloat) {
        zoomScale = max(1.0, min(3.0, value))
        magnificationLevel = zoomScale
    }

    private func handleMagnificationEnd() {
        if zoomScale < 1.2 {
            withAnimation(.spring()) {
                zoomScale = 1.0
                zoomOffset = .zero
            }
        }
    }

    private func handleAdvancedTapGesture(at location: CGPoint) {
        let now = Date()
        let timeSinceLastTap = now.timeIntervalSince(lastTapTime)

        if timeSinceLastTap < 0.3 {
            tapCount += 1
        } else {
            tapCount = 1
        }

        lastTapTime = now

        switch tapCount {
        case 1:
            // Single tap - toggle controls
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                if self.tapCount == 1 {
                    self.toggleControls()
                }
            }
        case 2:
            // Double tap - next slide
            playHapticFeedback(.medium)
            state.goToNextSlide()
        case 3:
            // Triple tap - toggle drawing mode
            playHapticFeedback(.heavy)
            toggleDrawingMode()
        default:
            break
        }
    }

    // MARK: - 🎮 Feature Toggle Functions
    private func toggleControls() {
        withAnimation(.easeInOut(duration: 0.3)) {
            showControls.toggle()
            controlsOpacity = showControls ? 1.0 : 0.0
        }

        if showControls {
            startAutoHideTimer()
        } else {
            autoHideTimer?.invalidate()
        }
    }

    private func toggleLaserPointer() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showLaserPointer.toggle()
        }

        if showLaserPointer {
            playHapticFeedback(.medium)
            laserPointerPosition = CGPoint(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY)
        }
    }

    private func toggleDrawingMode() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            isDrawingMode.toggle()
            showDrawingPalette = isDrawingMode
        }

        playHapticFeedback(isDrawingMode ? .medium : .light)
    }

    private func toggleMagnifier() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showMagnifier.toggle()
        }

        if showMagnifier {
            magnifierPosition = CGPoint(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY)
            playHapticFeedback(.medium)
        }
    }

    private func toggleSpotlight() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showSpotlight.toggle()
        }

        if showSpotlight {
            spotlightPosition = CGPoint(x: UIScreen.main.bounds.midX, y: UIScreen.main.bounds.midY)
            playHapticFeedback(.medium)
        }
    }

    private func toggleNotes() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            showNotes.toggle()
        }
        playHapticFeedback(.light)
    }

    private func togglePresentation() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            state.toggleAutoAdvance()
        }
        playHapticFeedback(.light)
    }

    private func toggleLaser() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            showLaserPointer.toggle()
        }
        playHapticFeedback(.light)
    }

    private func showQuickNavigation() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            showQuickNav = true
        }
        playHapticFeedback(.medium)
    }

    // MARK: - 🎵 Audio & Haptic Functions
    private func playHapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard enableHapticFeedback else { return }

        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    // MARK: - ⚙️ Setup Functions
    private func setupAdvancedFeatures() {
        // Setup haptic engine
        do {
            hapticEngine = try CHHapticEngine()
            try hapticEngine?.start()
        } catch {
            print("Failed to setup haptic engine: \(error)")
        }

        // Setup initial positions
        let screenBounds = UIScreen.main.bounds
        laserPointerPosition = CGPoint(x: screenBounds.midX, y: screenBounds.midY)
        magnifierPosition = CGPoint(x: screenBounds.midX, y: screenBounds.midY)
        spotlightPosition = CGPoint(x: screenBounds.midX, y: screenBounds.midY)
    }

    private func cleanupAdvancedFeatures() {
        autoHideTimer?.invalidate()
        hapticEngine?.stop()

        // Cleanup pencil manager
        pencilManager.cleanup()
    }

    private func endPresentation() {
        // Save the presentation
        onSave()

        // Stop the presentation state
        state.stop()

        // Clean up advanced features
        cleanupAdvancedFeatures()

        // Provide haptic feedback
        playHapticFeedback(.medium)
    }

    private func handleKeyPress(_ keyCode: Int) {
        switch keyCode {
        case 53: // Escape key
            endPresentation()
        case 49: // Space key
            state.goToNextSlide()
            playHapticFeedback(.medium)
        case 123: // Left arrow
            state.goToPreviousSlide()
            playHapticFeedback(.light)
        case 124: // Right arrow
            state.goToNextSlide()
            playHapticFeedback(.medium)
        case 125: // Down arrow
            state.goToNextSlide()
            playHapticFeedback(.medium)
        case 126: // Up arrow
            state.goToPreviousSlide()
            playHapticFeedback(.light)
        case 6: // Z key - Toggle drawing mode
            toggleDrawingMode()
        case 11: // B key - Toggle laser pointer
            toggleLaserPointer()
        case 45: // N key - Toggle notes
            toggleNotes()
        case 38: // J key - Quick navigation
            showQuickNavigation()
        case 13: // W key - Toggle welcome hints
            if !showWelcomeHints {
                showWelcomeHints = true
                welcomeHintsOpacity = 1.0
            }
        default:
            break
        }
    }

    private func startAutoHideTimer() {
        autoHideTimer?.invalidate()
        autoHideTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: false) { _ in
            withAnimation(.easeInOut(duration: 0.3)) {
                showControls = false
                controlsOpacity = 0.0
            }
        }
    }
}

// MARK: - 🎨 Ultimate Control Button
struct UltimateControlButton: View {
    let systemName: String
    let label: String
    let isEnabled: Bool
    let color: Color
    var isPrimary: Bool = false
    var isActive: Bool = false
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: {
            if isEnabled {
                action()
            }
        }) {
            VStack(spacing: 6) {
                Image(systemName: systemName)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(buttonForegroundColor)

                Text(label)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(buttonForegroundColor)
            }
            .frame(width: 60, height: 60)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(buttonBackgroundColor)
                    .shadow(color: shadowColor, radius: isPressed ? 2 : 6, x: 0, y: isPressed ? 1 : 3)
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: isPressed)
        }
        .disabled(!isEnabled)
        .buttonStyle(PlainButtonStyle())
        .pressEvents {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                isPressed = true
            }
        } onRelease: {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                isPressed = false
            }
        }
    }

    private var buttonForegroundColor: Color {
        if !isEnabled {
            return .white.opacity(0.4)
        }

        if isActive {
            return .white
        }

        return isPrimary ? .white : color
    }

    private var buttonBackgroundColor: Color {
        if !isEnabled {
            return .white.opacity(0.1)
        }

        if isActive {
            return color
        }

        return isPrimary ? color : .white.opacity(0.15)
    }

    private var shadowColor: Color {
        if isActive || isPrimary {
            return color.opacity(0.4)
        }
        return .black.opacity(0.2)
    }
}

// MARK: - 🌟 Particle Effect View
struct ParticleEffectView: View {
    @State private var particles: [Particle] = []

    struct Particle: Identifiable {
        let id = UUID()
        var position: CGPoint
        var velocity: CGVector
        var opacity: Double
        var size: CGFloat
    }

    var body: some View {
        Canvas { context, size in
            for particle in particles {
                context.opacity = particle.opacity
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: particle.position.x - particle.size/2,
                        y: particle.position.y - particle.size/2,
                        width: particle.size,
                        height: particle.size
                    )),
                    with: .color(.white)
                )
            }
        }
        .onAppear {
            createParticles()
            startAnimation()
        }
    }

    private func createParticles() {
        particles = (0..<20).map { _ in
            Particle(
                position: CGPoint(
                    x: Double.random(in: 0...UIScreen.main.bounds.width),
                    y: Double.random(in: 0...UIScreen.main.bounds.height)
                ),
                velocity: CGVector(
                    dx: Double.random(in: -0.5...0.5),
                    dy: Double.random(in: -0.5...0.5)
                ),
                opacity: Double.random(in: 0.1...0.3),
                size: CGFloat.random(in: 1...3)
            )
        }
    }

    private func startAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            updateParticles()
        }
    }

    private func updateParticles() {
        for i in particles.indices {
            particles[i].position.x += particles[i].velocity.dx
            particles[i].position.y += particles[i].velocity.dy

            // Wrap around screen
            if particles[i].position.x < 0 {
                particles[i].position.x = UIScreen.main.bounds.width
            } else if particles[i].position.x > UIScreen.main.bounds.width {
                particles[i].position.x = 0
            }

            if particles[i].position.y < 0 {
                particles[i].position.y = UIScreen.main.bounds.height
            } else if particles[i].position.y > UIScreen.main.bounds.height {
                particles[i].position.y = 0
            }
        }
    }
}

// MARK: - 🖊️ Responsive PencilKit Canvas
struct ResponsivePencilKitCanvasView: UIViewRepresentable {
    @Binding var canvasView: PKCanvasView
    @Binding var tool: PKInkingTool
    @Binding var isDrawingMode: Bool

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.tool = tool
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.drawingPolicy = .pencilOnly
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        uiView.tool = tool
        uiView.isUserInteractionEnabled = isDrawingMode
    }
}

// MARK: - 🕐 Date Formatter Extension
extension DateFormatter {
    static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }()
}

// MARK: - Key Event Handling
struct KeyEventHandlingView: UIViewRepresentable {
    let onKeyPress: (Int) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = KeyCatchingView()
        view.onKeyPress = onKeyPress
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        // No updates needed
    }
}

class KeyCatchingView: UIView {
    var onKeyPress: ((Int) -> Void)?

    override var canBecomeFirstResponder: Bool {
        return true
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        becomeFirstResponder()
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        for press in presses {
            if let key = press.key {
                onKeyPress?(Int(key.keyCode.rawValue))
            }
        }
        super.pressesBegan(presses, with: event)
    }
}

// MARK: - Editable Notes View
struct EditableNotesView: View {
    let slide: Slide
    let onNotesChanged: (String) -> Void

    @State private var notes: String
    @State private var isEditing = false

    init(slide: Slide, onNotesChanged: @escaping (String) -> Void) {
        self.slide = slide
        self.onNotesChanged = onNotesChanged
        self._notes = State(initialValue: slide.notes)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if notes.isEmpty && !isEditing {
                // Empty state
                Button(action: { isEditing = true }) {
                    HStack {
                        Image(systemName: "plus.circle")
                            .foregroundColor(.blue)
                        Text("Add notes for this slide...")
                            .foregroundColor(.white.opacity(0.7))
                        Spacer()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Notes editor
                TextEditor(text: $notes)
                    .foregroundColor(.white)
                    .background(Color.clear)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .onChange(of: notes) { _, newValue in
                        onNotesChanged(newValue)
                    }
                    .onTapGesture {
                        isEditing = true
                    }

                // Character count
                HStack {
                    Spacer()
                    Text("\(notes.count) characters")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.5))
                }
            }
        }
        .onChange(of: slide.notes) { _, newNotes in
            if notes != newNotes {
                notes = newNotes
            }
        }
    }
}

#Preview {
    UltimatePresentationView(onSave: {})
        .environmentObject(PresentationState())
        .environmentObject(ExternalDisplayManager(presentationState: PresentationState()))
}
