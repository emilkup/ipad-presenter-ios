import SwiftUI

// MARK: - NormalizedRect Definition
struct NormalizedRect {
    var x: CGFloat
    var y: CGFloat
    var width: CGFloat
    var height: CGFloat

    init(x: CGFloat = 0, y: CGFloat = 0, width: CGFloat = 0, height: CGFloat = 0) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    init(_ cgRect: CGRect) {
        self.x = cgRect.origin.x
        self.y = cgRect.origin.y
        self.width = cgRect.size.width
        self.height = cgRect.size.height
    }

    var minX: CGFloat { x }
    var minY: CGFloat { y }
    var maxX: CGFloat { x + width }
    var maxY: CGFloat { y + height }

    var cgRect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }
    var midX: CGFloat { x + width / 2 }
    var midY: CGFloat { y + height / 2 }
}
import CoreGraphics

struct LayoutCustomizationView: View {
    @StateObject private var layoutManager = LayoutManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showLayoutEditor = false
    @State private var selectedPresetId: UUID?

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                enhancedHeader
                modernPresetsList
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Layout Studio")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showLayoutEditor) {
                AdvancedLayoutEditor()
                    .environmentObject(layoutManager)
            }
        }
    }

    private var enhancedHeader: some View {
        VStack(spacing: 24) {
            // Animated header with floating elements
            ZStack {
                Circle()
                    .fill(.blue.opacity(0.1))
                    .frame(width: 100, height: 100)

                Image(systemName: "rectangle.3.group.fill")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .pulse()
            }

            VStack(spacing: 12) {
                Text("Layout Studio")
                    .font(.system(.title, design: .rounded, weight: .bold))

                Text("Design your perfect presentation layout with real-time editing and smart components")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }

            // Enhanced action button
            Button(action: {
                HapticFeedback.impact(.medium)
                showLayoutEditor = true
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "wand.and.stars")
                        .font(.title3)
                    Text("Open Layout Editor")
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: 16)
                )
                .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(.plain)

            // Quick stats
            HStack(spacing: 20) {
                QuickStatCard(
                    icon: "rectangle.3.group",
                    value: "\(layoutManager.currentLayout.count)",
                    label: "Components",
                    color: .blue
                )

                QuickStatCard(
                    icon: "bookmark.fill",
                    value: "\(layoutManager.presets.count)",
                    label: "Presets",
                    color: .green
                )

                QuickStatCard(
                    icon: "paintbrush.fill",
                    value: "Custom",
                    label: "Theme",
                    color: .purple
                )
            }
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
    }

    private var modernPresetsList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Current layout preview
                currentLayoutCard

                // Preset grid
                presetGrid

                // Action buttons
                actionButtons
            }
            .padding(20)
        }
    }

    private var currentLayoutCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Current Layout")
                        .font(.headline)
                        .fontWeight(.semibold)

                    Text("\(layoutManager.currentLayout.filter(\.isVisible).count) visible components")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button(action: { showLayoutEditor = true }) {
                    Image(systemName: "pencil.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }

            // Mini layout preview
            LayoutPreviewMini(components: layoutManager.currentLayout)
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var presetGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Layout Presets")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Button(action: saveCurrentLayoutAsPreset) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(.green)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                ForEach(layoutManager.presets) { preset in
                    PresetCard(
                        preset: preset,
                        isSelected: selectedPresetId == preset.id,
                        onSelect: {
                            selectedPresetId = preset.id
                            layoutManager.applyPreset(preset)
                            HapticFeedback.selection()
                        },
                        onDelete: {
                            layoutManager.deletePreset(preset)
                            HapticFeedback.impact(.light)
                        }
                    )
                }
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            // Quick layout templates
            templateButtons

            // Standard actions
            standardActions
        }
    }

    private var templateButtons: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Templates")
                .font(.headline)
                .fontWeight(.semibold)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                TemplateButton(
                    title: "Standard",
                    subtitle: "Classic layout with basic tools",
                    icon: "rectangle.grid.1x2",
                    action: applyStandardTemplate
                )

                TemplateButton(
                    title: "Drawing Focus",
                    subtitle: "Optimized for annotation",
                    icon: "pencil.and.outline",
                    action: applyDrawingTemplate
                )

                TemplateButton(
                    title: "Presenter Pro",
                    subtitle: "Full presenter toolkit",
                    icon: "person.fill.checkmark",
                    action: applyPresenterTemplate
                )

                TemplateButton(
                    title: "Minimal",
                    subtitle: "Clean and simple",
                    icon: "minus.circle",
                    action: applyMinimalTemplate
                )
            }
        }
    }

    private var standardActions: some View {
        VStack(spacing: 12) {
            Button(action: resetToDefault) {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Reset to Default")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                .foregroundColor(.orange)
            }

            Button(action: duplicateCurrentLayout) {
                HStack {
                    Image(systemName: "doc.on.doc")
                    Text("Duplicate Layout")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                .foregroundColor(.blue)
            }
        }
    }

    private func saveCurrentLayoutAsPreset() {
        let presetName = "Custom Layout \(layoutManager.presets.count + 1)"
        layoutManager.saveCurrentLayoutAsPreset(name: presetName)
        HapticFeedback.notification(.success)
    }

    private func resetToDefault() {
        // Reset to default layout
        layoutManager.currentLayout = [
            LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0.05, y: 0.05, width: 0.6, height: 0.9)),
            LayoutComponent(componentType: .nextSlidePreview, frame: CGRect(x: 0.7, y: 0.05, width: 0.25, height: 0.2), isVisible: true),
            LayoutComponent(componentType: .notesPanel, frame: CGRect(x: 0.7, y: 0.3, width: 0.25, height: 0.65), isVisible: true),
            LayoutComponent(componentType: .timer, frame: CGRect(x: 0.05, y: 0.95, width: 0.15, height: 0.05), isVisible: false)
        ]
        selectedPresetId = nil
        HapticFeedback.notification(.warning)
    }

    private func duplicateCurrentLayout() {
        let duplicateName = "Copy of Layout \(layoutManager.presets.count + 1)"
        layoutManager.saveCurrentLayoutAsPreset(name: duplicateName)
        HapticFeedback.notification(.success)
    }

    // MARK: - Template Functions

    private func applyStandardTemplate() {
        layoutManager.currentLayout = [
            LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0.05, y: 0.1, width: 0.6, height: 0.7)),
            LayoutComponent(componentType: .nextSlidePreview, frame: CGRect(x: 0.7, y: 0.1, width: 0.25, height: 0.2)),
            LayoutComponent(componentType: .notesPanel, frame: CGRect(x: 0.7, y: 0.35, width: 0.25, height: 0.3)),
            LayoutComponent(componentType: .timer, frame: CGRect(x: 0.7, y: 0.7, width: 0.12, height: 0.06)),
            LayoutComponent(componentType: .slideCounter, frame: CGRect(x: 0.83, y: 0.7, width: 0.12, height: 0.06)),
            LayoutComponent(componentType: .progressBar, frame: CGRect(x: 0.05, y: 0.85, width: 0.6, height: 0.03)),
            LayoutComponent(componentType: .previousButton, frame: CGRect(x: 0.05, y: 0.9, width: 0.08, height: 0.08)),
            LayoutComponent(componentType: .playPauseButton, frame: CGRect(x: 0.15, y: 0.9, width: 0.08, height: 0.08)),
            LayoutComponent(componentType: .nextButton, frame: CGRect(x: 0.25, y: 0.9, width: 0.08, height: 0.08))
        ]
        HapticFeedback.notification(.success)
    }

    private func applyDrawingTemplate() {
        layoutManager.currentLayout = [
            LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0.15, y: 0.1, width: 0.7, height: 0.7)),
            LayoutComponent(componentType: .drawingPalette, frame: CGRect(x: 0.02, y: 0.2, width: 0.1, height: 0.25)),
            LayoutComponent(componentType: .pencilTool, frame: CGRect(x: 0.02, y: 0.48, width: 0.05, height: 0.05)),
            LayoutComponent(componentType: .highlighterTool, frame: CGRect(x: 0.07, y: 0.48, width: 0.05, height: 0.05)),
            LayoutComponent(componentType: .eraserTool, frame: CGRect(x: 0.02, y: 0.55, width: 0.05, height: 0.05)),
            LayoutComponent(componentType: .laserPointer, frame: CGRect(x: 0.07, y: 0.55, width: 0.05, height: 0.05)),
            LayoutComponent(componentType: .nextSlidePreview, frame: CGRect(x: 0.88, y: 0.15, width: 0.1, height: 0.08)),
            LayoutComponent(componentType: .timer, frame: CGRect(x: 0.88, y: 0.25, width: 0.1, height: 0.06)),
            LayoutComponent(componentType: .slideCounter, frame: CGRect(x: 0.88, y: 0.33, width: 0.1, height: 0.06)),
            LayoutComponent(componentType: .previousButton, frame: CGRect(x: 0.15, y: 0.83, width: 0.08, height: 0.08)),
            LayoutComponent(componentType: .nextButton, frame: CGRect(x: 0.77, y: 0.83, width: 0.08, height: 0.08))
        ]
        HapticFeedback.notification(.success)
    }

    private func applyPresenterTemplate() {
        layoutManager.currentLayout = [
            LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0.25, y: 0.05, width: 0.5, height: 0.6)),
            LayoutComponent(componentType: .nextSlidePreview, frame: CGRect(x: 0.78, y: 0.05, width: 0.2, height: 0.15)),
            LayoutComponent(componentType: .notesPanel, frame: CGRect(x: 0.02, y: 0.05, width: 0.2, height: 0.4)),
            LayoutComponent(componentType: .speakerNotes, frame: CGRect(x: 0.02, y: 0.48, width: 0.2, height: 0.15)),
            LayoutComponent(componentType: .timer, frame: CGRect(x: 0.78, y: 0.22, width: 0.09, height: 0.06)),
            LayoutComponent(componentType: .slideCounter, frame: CGRect(x: 0.89, y: 0.22, width: 0.09, height: 0.06)),
            LayoutComponent(componentType: .batteryIndicator, frame: CGRect(x: 0.78, y: 0.3, width: 0.08, height: 0.04)),
            LayoutComponent(componentType: .connectionStatus, frame: CGRect(x: 0.88, y: 0.3, width: 0.08, height: 0.04)),
            LayoutComponent(componentType: .progressBar, frame: CGRect(x: 0.25, y: 0.67, width: 0.5, height: 0.03)),
            LayoutComponent(componentType: .previousButton, frame: CGRect(x: 0.25, y: 0.72, width: 0.08, height: 0.08)),
            LayoutComponent(componentType: .playPauseButton, frame: CGRect(x: 0.35, y: 0.72, width: 0.08, height: 0.08)),
            LayoutComponent(componentType: .nextButton, frame: CGRect(x: 0.45, y: 0.72, width: 0.08, height: 0.08)),
            LayoutComponent(componentType: .jumpToSlideButton, frame: CGRect(x: 0.57, y: 0.72, width: 0.08, height: 0.08)),
            LayoutComponent(componentType: .fullscreenButton, frame: CGRect(x: 0.67, y: 0.72, width: 0.08, height: 0.08)),
            LayoutComponent(componentType: .laserPointer, frame: CGRect(x: 0.25, y: 0.82, width: 0.05, height: 0.05)),
            LayoutComponent(componentType: .pencilTool, frame: CGRect(x: 0.32, y: 0.82, width: 0.05, height: 0.05)),
            LayoutComponent(componentType: .pageOverview, frame: CGRect(x: 0.6, y: 0.82, width: 0.15, height: 0.12)),
            LayoutComponent(componentType: .bookmarks, frame: CGRect(x: 0.78, y: 0.82, width: 0.08, height: 0.12)),
            LayoutComponent(componentType: .menuButton, frame: CGRect(x: 0.88, y: 0.9, width: 0.05, height: 0.05))
        ]
        HapticFeedback.notification(.success)
    }

    private func applyMinimalTemplate() {
        layoutManager.currentLayout = [
            LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.7)),
            LayoutComponent(componentType: .progressBar, frame: CGRect(x: 0.1, y: 0.82, width: 0.8, height: 0.02)),
            LayoutComponent(componentType: .previousButton, frame: CGRect(x: 0.1, y: 0.88, width: 0.06, height: 0.06)),
            LayoutComponent(componentType: .nextButton, frame: CGRect(x: 0.84, y: 0.88, width: 0.06, height: 0.06)),
            LayoutComponent(componentType: .slideCounter, frame: CGRect(x: 0.44, y: 0.88, width: 0.12, height: 0.06))
        ]
        HapticFeedback.notification(.success)
    }
}

struct AdvancedLayoutEditor: View {
    @EnvironmentObject var layoutManager: LayoutManager
    @Environment(\.dismiss) private var dismiss

    @State private var selectedComponentId: UUID?
    @State private var snappingGuides: [SnappingGuide] = []
    @State private var isPreviewMode = false
    @State private var scale: CGFloat = 1.0
    @State private var dragOffset: CGSize = .zero
    @State private var isDragging = false
    @State private var showingComponentPalette = false
    @State private var undoStack: [LayoutSnapshot] = []
    @State private var redoStack: [LayoutSnapshot] = []

    var body: some View {
        NavigationView {
            GeometryReader { geometry in
                ZStack {
                    editorBackground(geometry: geometry)

                    // Main editing canvas
                    Group {
                        if isPreviewMode {
                            previewCanvas(geometry: geometry)
                        } else {
                            editingCanvas(geometry: geometry)
                        }
                    }
                    .scaleEffect(scale)
                    .offset(dragOffset)
                    .gesture(canvasPanGesture)

                    // Snapping guides overlay
                    snappingGuidesOverlay(geometry: geometry)

                    // Selection tools overlay
                    if !isPreviewMode {
                        selectionToolsOverlay(geometry: geometry)
                    }
                }
                .clipped()
            }
            .navigationTitle("Layout Editor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarLeading) {
                    toolbarLeadingButtons
                }

                ToolbarItem(placement: .principal) {
                    modeSegmentedControl
                }

                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    toolbarTrailingButtons
                }
            }
            .sheet(isPresented: $showingComponentPalette) {
                ComponentPalette { componentType in
                    addComponent(componentType)
                }
            }
        }
        .onAppear {
            saveStateToUndoStack()
        }
    }

    // MARK: - Canvas Views

    private func editingCanvas(geometry: GeometryProxy) -> some View {
        ForEach($layoutManager.currentLayout) { $component in
            if component.isVisible {
                InteractiveComponentView(
                    component: $component,
                    containerSize: geometry.size,
                    selectedComponentId: $selectedComponentId,
                    onDragStarted: { id in
                        generateSnappingGuides(for: id, in: geometry.size)
                        saveStateToUndoStack()
                    },
                    onDragChanged: { id, value in
                        updateSnappingGuides(for: id, with: value, in: geometry.size)
                    },
                    onDragEnded: {
                        clearSnappingGuides()
                    },
                    onResizeStarted: {
                        saveStateToUndoStack()
                    },
                    onSelected: { id in
                        selectedComponentId = id
                        HapticFeedback.selection()
                    }
                )
                .zIndex(selectedComponentId == component.id ? 100 : 1)
            }
        }
    }

    private func previewCanvas(geometry: GeometryProxy) -> some View {
        ForEach(layoutManager.currentLayout.filter(\.isVisible)) { component in
            PreviewComponentView(
                component: component,
                containerSize: geometry.size
            )
        }
    }

    // MARK: - Background and Overlays

    private func editorBackground(geometry: GeometryProxy) -> some View {
        ZStack {
            // Base background
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            // Smart grid that adapts to zoom level
            SmartGridBackground(
                size: geometry.size,
                scale: scale,
                showGrid: !isPreviewMode
            )

            // Rulers for precise positioning
            if !isPreviewMode && scale > 0.5 {
                RulersOverlay(
                    size: geometry.size,
                    scale: scale,
                    offset: dragOffset
                )
            }
        }
    }

    private func snappingGuidesOverlay(geometry: GeometryProxy) -> some View {
        ForEach(snappingGuides, id: \.id) { guide in
            SnappingGuideView(guide: guide, containerSize: geometry.size)
        }
    }

    private func selectionToolsOverlay(geometry: GeometryProxy) -> some View {
        Group {
            if let selectedId = selectedComponentId,
               layoutManager.currentLayout.first(where: { $0.id == selectedId }) != nil {
                ComponentInspector(
                    component: binding(for: selectedId),
                    containerSize: geometry.size,
                    onDelete: {
                        deleteComponent(selectedId)
                    },
                    onDuplicate: {
                        duplicateComponent(selectedId)
                    }
                )
            }
        }
    }

    // MARK: - Toolbar Components

    private var toolbarLeadingButtons: some View {
        HStack(spacing: 8) {
            Button(action: undo) {
                Image(systemName: "arrow.uturn.backward")
            }
            .disabled(undoStack.isEmpty)

            Button(action: redo) {
                Image(systemName: "arrow.uturn.forward")
            }
            .disabled(redoStack.isEmpty)

            Menu {
                componentVisibilityMenu
            } label: {
                Image(systemName: "eye")
            }
        }
    }

    private var modeSegmentedControl: some View {
        Picker("Mode", selection: $isPreviewMode) {
            Label("Edit", systemImage: "pencil").tag(false)
            Label("Preview", systemImage: "eye").tag(true)
        }
        .pickerStyle(SegmentedPickerStyle())
        .frame(width: 140)
    }

    private var toolbarTrailingButtons: some View {
        HStack(spacing: 8) {
            Button(action: { showingComponentPalette = true }) {
                Image(systemName: "plus")
            }

            Button(action: resetZoom) {
                Image(systemName: "viewfinder")
            }

            Button("Done") {
                dismiss()
            }
            .fontWeight(.semibold)
        }
    }

    private var componentVisibilityMenu: some View {
        ForEach($layoutManager.currentLayout) { $component in
            Toggle(isOn: $component.isVisible) {
                Label(component.componentType.defaultName, systemImage: component.componentType.systemImage)
            }
        }
    }

    // MARK: - Gestures

    private var canvasPanGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                if selectedComponentId == nil {
                    dragOffset = value.translation
                }
            }
            .onEnded { _ in
                if selectedComponentId == nil {
                    withAnimation(.spring()) {
                        dragOffset = .zero
                    }
                }
            }
    }

    // MARK: - Helper Methods

    private func binding(for componentId: UUID) -> Binding<LayoutComponent> {
        guard let index = layoutManager.currentLayout.firstIndex(where: { $0.id == componentId }) else {
            fatalError("Component not found")
        }
        return $layoutManager.currentLayout[index]
    }

    private func generateSnappingGuides(for componentId: UUID, in containerSize: CGSize) {
        snappingGuides = SnappingGuideGenerator.generate(
            for: componentId,
            in: layoutManager.currentLayout,
            containerSize: containerSize
        )
    }

    private func updateSnappingGuides(for componentId: UUID, with dragValue: DragGesture.Value, in containerSize: CGSize) {
        snappingGuides = SnappingGuideGenerator.updateForDrag(
            componentId: componentId,
            dragValue: dragValue,
            in: layoutManager.currentLayout,
            containerSize: containerSize
        )
    }

    private func clearSnappingGuides() {
        withAnimation(.easeOut(duration: 0.2)) {
            snappingGuides = []
        }
    }

    private func addComponent(_ type: ComponentType) {
        let newComponent = LayoutComponent(
            componentType: type,
            frame: CGRect(
                x: 0.1,
                y: 0.1,
                width: type.defaultSize.width,
                height: type.defaultSize.height
            )
        )
        layoutManager.currentLayout.append(newComponent)
        selectedComponentId = newComponent.id
        saveStateToUndoStack()
        HapticFeedback.impact(.medium)
    }

    private func deleteComponent(_ componentId: UUID) {
        layoutManager.currentLayout.removeAll { $0.id == componentId }
        selectedComponentId = nil
        saveStateToUndoStack()
        HapticFeedback.impact(.light)
    }

    private func duplicateComponent(_ componentId: UUID) {
        guard let component = layoutManager.currentLayout.first(where: { $0.id == componentId }) else { return }

        var duplicate = component
        duplicate.id = UUID()
        duplicate.frame = CGRect(
            x: duplicate.frame.origin.x + 0.05,
            y: duplicate.frame.origin.y + 0.05,
            width: duplicate.frame.width,
            height: duplicate.frame.height
        )

        layoutManager.currentLayout.append(duplicate)
        selectedComponentId = duplicate.id
        saveStateToUndoStack()
        HapticFeedback.impact(.medium)
    }

    private func resetZoom() {
        withAnimation(.spring()) {
            scale = 1.0
            dragOffset = .zero
        }
    }

    private func saveStateToUndoStack() {
        let snapshot = LayoutSnapshot(components: layoutManager.currentLayout)
        undoStack.append(snapshot)
        redoStack.removeAll()

        // Limit undo stack size
        if undoStack.count > 20 {
            undoStack.removeFirst()
        }
    }

    private func undo() {
        guard let lastState = undoStack.popLast() else { return }

        let currentSnapshot = LayoutSnapshot(components: layoutManager.currentLayout)
        redoStack.append(currentSnapshot)

        layoutManager.currentLayout = lastState.components
        selectedComponentId = nil
        HapticFeedback.impact(.light)
    }

    private func redo() {
        guard let nextState = redoStack.popLast() else { return }

        saveStateToUndoStack()
        layoutManager.currentLayout = nextState.components
        selectedComponentId = nil
        HapticFeedback.impact(.light)
    }
}

// MARK: - Supporting Views and Components

struct QuickStatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
                .frame(width: 24, height: 24)

            Text(value)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.primary)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct LayoutPreviewMini: View {
    let components: [LayoutComponent]

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.quaternary)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.tertiary, lineWidth: 1)
                    )

                ForEach(components.filter(\.isVisible)) { component in
                    let frame = component.frame.denormalize(to: geometry.size)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(component.componentType.color.opacity(0.7))
                        .frame(width: frame.width, height: frame.height)
                        .position(x: frame.midX, y: frame.midY)
                }
            }
        }
        .frame(height: 80)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct PresetCard: View {
    let preset: LayoutPreset
    let isSelected: Bool
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Mini preview
            LayoutPreviewMini(components: preset.components)

            VStack(spacing: 4) {
                Text(preset.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)

                Text("\(preset.components.filter(\.isVisible).count) components")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 8) {
                Button("Select") {
                    onSelect()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .foregroundColor(.red)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? .blue.opacity(0.1) : .gray.opacity(0.1))
                .stroke(isSelected ? .blue : .clear, lineWidth: 2)
        )
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

struct InteractiveComponentView: View {
    @Binding var component: LayoutComponent
    let containerSize: CGSize
    @Binding var selectedComponentId: UUID?

    let onDragStarted: (UUID) -> Void
    let onDragChanged: (UUID, DragGesture.Value) -> Void
    let onDragEnded: () -> Void
    let onResizeStarted: () -> Void
    let onSelected: (UUID) -> Void

    @State private var isDragging = false
    @State private var isResizing = false
    @State private var dragOffset: CGSize = .zero
    @State private var initialFrame: NormalizedRect = NormalizedRect()

    private var isSelected: Bool {
        selectedComponentId == component.id
    }

    var body: some View {
        let frame = component.frame.denormalize(to: containerSize)

        ZStack {
            // Main component body
            componentBody(frame: frame)

            // Selection and resize handles
            if isSelected {
                selectionOverlay(frame: frame)
            }
        }
        .position(
            x: frame.midX + dragOffset.width,
            y: frame.midY + dragOffset.height
        )
        .gesture(dragGesture)
        .onTapGesture {
            onSelected(component.id)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isSelected)
        .animation(.spring(response: 0.2, dampingFraction: 0.9), value: isDragging)
    }

    private func componentBody(frame: CGRect) -> some View {
        ZStack {
            // Base shape with component-specific styling
            RoundedRectangle(cornerRadius: component.componentType.isInteractive ? 8 : 12)
                .fill(component.componentType.category.color.opacity(component.componentType.isInteractive ? 0.9 : 0.8))
                .overlay(
                    RoundedRectangle(cornerRadius: component.componentType.isInteractive ? 8 : 12)
                        .strokeBorder(
                            isSelected ? .blue : component.componentType.category.color,
                            lineWidth: isSelected ? 3 : (component.componentType.isInteractive ? 2 : 1.5)
                        )
                )

            // Component content
            componentContent(frame: frame)
        }
        .frame(width: frame.width, height: frame.height)
        .shadow(
            color: .black.opacity(isSelected ? 0.3 : 0.15),
            radius: isSelected ? 12 : 6,
            x: 0,
            y: isSelected ? 6 : 3
        )
        .scaleEffect(isDragging ? 1.05 : (isSelected ? 1.02 : 1.0))
    }

    @ViewBuilder
    private func componentContent(frame: CGRect) -> some View {
        switch component.componentType.category {
        case .presentation:
            presentationContent(frame: frame)
        case .navigation:
            navigationContent
        case .drawing:
            drawingContent
        case .interactive:
            interactiveContent
        case .status:
            statusContent
        }
    }

    @ViewBuilder
    private func presentationContent(frame: CGRect) -> some View {
        VStack(spacing: 6) {
            Image(systemName: component.componentType.systemImage)
                .font(.title2)
                .foregroundColor(.white)

            Text(component.componentType.shortName)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.white)

            if isSelected {
                Text("\(Int(frame.width))×\(Int(frame.height))")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.8))
            }
        }
    }

    @ViewBuilder
    private var navigationContent: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.2))
                    .frame(width: 28, height: 28)

                Image(systemName: component.componentType.systemImage)
                    .font(.title3)
                    .foregroundColor(.white)
            }

            Text(component.componentType.shortName)
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundColor(.white)
        }
    }

    @ViewBuilder
    private var drawingContent: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(.white.opacity(0.2))
                    .frame(width: 24, height: 18)

                Image(systemName: component.componentType.systemImage)
                    .font(.caption)
                    .foregroundColor(.white)
            }

            Text(component.componentType.shortName)
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var interactiveContent: some View {
        VStack(spacing: 3) {
            Image(systemName: component.componentType.systemImage)
                .font(.title3)
                .foregroundColor(.white)

            Text(component.componentType.shortName)
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .lineLimit(1)

            // Interactive indicator
            HStack(spacing: 2) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(.white.opacity(0.6))
                        .frame(width: 2, height: 2)
                        .scaleEffect(isSelected ? 1.5 : 1.0)
                        .animation(
                            .easeInOut(duration: 0.8)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.2),
                            value: isSelected
                        )
                }
            }
        }
    }

    @ViewBuilder
    private var statusContent: some View {
        HStack(spacing: 6) {
            Image(systemName: component.componentType.systemImage)
                .font(.caption)
                .foregroundColor(.white)

            VStack(alignment: .leading, spacing: 1) {
                Text(component.componentType.shortName)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.white)

                // Status-specific indicators
                switch component.componentType {
                case .batteryIndicator:
                    Text("85%")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.8))
                case .connectionStatus:
                    HStack(spacing: 2) {
                        Circle()
                            .fill(.green)
                            .frame(width: 4, height: 4)
                        Text("Connected")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.8))
                    }
                case .timer:
                    Text("12:34")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                default:
                    Text("Active")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.8))
                }
            }
        }
    }

    private func selectionOverlay(frame: CGRect) -> some View {
        Group {
            // Selection border glow
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.blue.opacity(0.3), lineWidth: 6)
                .frame(width: frame.width, height: frame.height)
                .blur(radius: 2)

            // Resize handles
            ForEach(ResizeHandle.allCases) { handle in
                ResizeHandleView(
                    handle: handle,
                    componentFrame: frame,
                    onResizeStarted: onResizeStarted,
                    onResize: { newFrame in
                        updateComponentFrame(newFrame)
                    }
                )
            }
        }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                if !isDragging {
                    isDragging = true
                    initialFrame = NormalizedRect(component.frame)
                    onDragStarted(component.id)
                }

                dragOffset = value.translation
                onDragChanged(component.id, value)

                // Update component position in real-time
                let normalizedTranslation = CGSize(
                    width: value.translation.width / containerSize.width,
                    height: value.translation.height / containerSize.height
                )

                component.frame = CGRect(
                    x: max(0, min(1 - component.frame.width, initialFrame.x + normalizedTranslation.width)),
                    y: max(0, min(1 - component.frame.height, initialFrame.y + normalizedTranslation.height)),
                    width: component.frame.width,
                    height: component.frame.height
                )
            }
            .onEnded { _ in
                isDragging = false
                dragOffset = .zero
                onDragEnded()
                HapticFeedback.impact(.light)
            }
    }

    private func updateComponentFrame(_ newFrame: CGRect) {
        component.frame = CGRect(
            x: newFrame.minX / containerSize.width,
            y: newFrame.minY / containerSize.height,
            width: newFrame.width / containerSize.width,
            height: newFrame.height / containerSize.height
        )
    }
}

struct ResizeHandleView: View {
    let handle: ResizeHandle
    let componentFrame: CGRect
    let onResizeStarted: () -> Void
    let onResize: (CGRect) -> Void

    @State private var dragOffset: CGSize = .zero

    var body: some View {
        Circle()
            .fill(.blue)
            .overlay(
                Circle()
                    .strokeBorder(.white, lineWidth: 2)
            )
            .frame(width: 12, height: 12)
            .position(handle.position(in: componentFrame))
            .offset(dragOffset)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if dragOffset == .zero {
                            onResizeStarted()
                        }
                        dragOffset = value.translation

                        let newFrame = handle.resizeFrame(
                            componentFrame,
                            by: value.translation
                        )
                        onResize(newFrame)
                    }
                    .onEnded { _ in
                        dragOffset = .zero
                        HapticFeedback.impact(.medium)
                    }
            )
    }
}

enum ResizeHandle: String, CaseIterable, Identifiable {
    case topLeft, topRight, bottomLeft, bottomRight
    case topCenter, bottomCenter, leftCenter, rightCenter

    var id: String { rawValue }

    func position(in frame: CGRect) -> CGPoint {
        switch self {
        case .topLeft: return CGPoint(x: frame.minX, y: frame.minY)
        case .topRight: return CGPoint(x: frame.maxX, y: frame.minY)
        case .bottomLeft: return CGPoint(x: frame.minX, y: frame.maxY)
        case .bottomRight: return CGPoint(x: frame.maxX, y: frame.maxY)
        case .topCenter: return CGPoint(x: frame.midX, y: frame.minY)
        case .bottomCenter: return CGPoint(x: frame.midX, y: frame.maxY)
        case .leftCenter: return CGPoint(x: frame.minX, y: frame.midY)
        case .rightCenter: return CGPoint(x: frame.maxX, y: frame.midY)
        }
    }

    func resizeFrame(_ frame: CGRect, by translation: CGSize) -> CGRect {
        var newFrame = frame

        switch self {
        case .topLeft:
            newFrame.origin.x += translation.width
            newFrame.origin.y += translation.height
            newFrame.size.width -= translation.width
            newFrame.size.height -= translation.height
        case .topRight:
            newFrame.origin.y += translation.height
            newFrame.size.width += translation.width
            newFrame.size.height -= translation.height
        case .bottomLeft:
            newFrame.origin.x += translation.width
            newFrame.size.width -= translation.width
            newFrame.size.height += translation.height
        case .bottomRight:
            newFrame.size.width += translation.width
            newFrame.size.height += translation.height
        case .topCenter:
            newFrame.origin.y += translation.height
            newFrame.size.height -= translation.height
        case .bottomCenter:
            newFrame.size.height += translation.height
        case .leftCenter:
            newFrame.origin.x += translation.width
            newFrame.size.width -= translation.width
        case .rightCenter:
            newFrame.size.width += translation.width
        }

        // Enforce minimum size
        newFrame.size.width = max(50, newFrame.size.width)
        newFrame.size.height = max(40, newFrame.size.height)

        return newFrame
    }
}

struct ComponentInspector: View {
    @Binding var component: LayoutComponent
    let containerSize: CGSize
    let onDelete: () -> Void
    let onDuplicate: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            // Component info
            HStack {
                Image(systemName: component.componentType.systemImage)
                    .foregroundColor(component.componentType.color)

                VStack(alignment: .leading, spacing: 2) {
                    Text(component.componentType.defaultName)
                        .font(.headline)
                    Text("ID: \(component.id.uuidString.prefix(8))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }

            // Position and size controls
            VStack(spacing: 12) {
                HStack {
                    Text("Position")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Spacer()
                }

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("X")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("X", value: Binding<Double>(
                            get: { Double(component.frame.origin.x) },
                            set: { component.frame.origin.x = CGFloat($0) }
                        ), format: .percent)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Y")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Y", value: Binding<Double>(
                            get: { Double(component.frame.origin.y) },
                            set: { component.frame.origin.y = CGFloat($0) }
                        ), format: .percent)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                }

                HStack {
                    Text("Size")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Spacer()
                }

                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Width")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Width", value: Binding<Double>(
                            get: { Double(component.frame.size.width) },
                            set: { component.frame.size.width = CGFloat($0) }
                        ), format: .percent)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Height")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Height", value: Binding<Double>(
                            get: { Double(component.frame.size.height) },
                            set: { component.frame.size.height = CGFloat($0) }
                        ), format: .percent)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                }
            }

            // Actions
            HStack(spacing: 12) {
                Button(action: onDuplicate) {
                    Label("Duplicate", systemImage: "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.bordered)

                Button(action: onDelete) {
                    Label("Delete", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .foregroundColor(.red)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .frame(width: 200)
    }
}

struct SmartGridBackground: View {
    let size: CGSize
    let scale: CGFloat
    let showGrid: Bool

    var body: some View {
        if showGrid {
            Path { path in
                let gridSize: CGFloat = max(20, 50 * scale)
                let cols = Int(size.width / gridSize) + 1
                let rows = Int(size.height / gridSize) + 1

                // Vertical lines
                for i in 0...cols {
                    let x = CGFloat(i) * gridSize
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                }

                // Horizontal lines
                for i in 0...rows {
                    let y = CGFloat(i) * gridSize
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                }
            }
            .stroke(.tertiary.opacity(0.5), lineWidth: 0.5)
        }
    }
}

struct RulersOverlay: View {
    let size: CGSize
    let scale: CGFloat
    let offset: CGSize

    var body: some View {
        // Implementation for rulers would go here
        EmptyView()
    }
}

struct SnappingGuideView: View {
    let guide: SnappingGuide
    let containerSize: CGSize

    var body: some View {
        Path { path in
            switch guide.type {
            case .vertical:
                path.move(to: CGPoint(x: guide.position, y: 0))
                path.addLine(to: CGPoint(x: guide.position, y: containerSize.height))
            case .horizontal:
                path.move(to: CGPoint(x: 0, y: guide.position))
                path.addLine(to: CGPoint(x: containerSize.width, y: guide.position))
            }
        }
        .stroke(.purple, lineWidth: 1)
        .opacity(0.8)
        .animation(.easeInOut(duration: 0.2), value: guide.position)
    }
}

struct ComponentPalette: View {
    let onAddComponent: (ComponentType) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: ComponentCategory = .presentation

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Category picker
                categoryPicker

                // Components grid
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                        ForEach(filteredComponents) { componentType in
                            ComponentPaletteCard(
                                componentType: componentType,
                                onAdd: {
                                    onAddComponent(componentType)
                                    HapticFeedback.impact(.medium)
                                    dismiss()
                                }
                            )
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Add Components")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(ComponentCategory.allCases, id: \.rawValue) { category in
                    CategoryButton(
                        category: category,
                        isSelected: selectedCategory == category,
                        onTap: {
                            selectedCategory = category
                            HapticFeedback.selection()
                        }
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .background(.regularMaterial)
    }

    private var filteredComponents: [ComponentType] {
        ComponentType.allCases.filter { $0.category == selectedCategory }
    }
}

struct CategoryButton: View {
    let category: ComponentCategory
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: category.icon)
                    .font(.caption)

                Text(category.rawValue)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .foregroundColor(isSelected ? .white : category.color)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(isSelected ? category.color : category.color.opacity(0.1))
            )
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

struct ComponentPaletteCard: View {
    let componentType: ComponentType
    let onAdd: () -> Void
    @State private var isPressed = false

    var body: some View {
        Button(action: onAdd) {
            VStack(spacing: 12) {
                // Interactive preview area
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(componentType.category.color.opacity(0.1))
                        .frame(height: 100)
                        .overlay(
                            // Component preview
                            componentPreview
                        )

                    // Interactive indicator
                    if componentType.isInteractive {
                        VStack {
                            HStack {
                                Spacer()
                                Image(systemName: "hand.tap.fill")
                                    .font(.caption2)
                                    .foregroundColor(componentType.category.color)
                                    .padding(4)
                                    .background(.white, in: Circle())
                                    .shadow(radius: 2)
                            }
                            Spacer()
                        }
                        .padding(8)
                    }
                }

                // Component info
                VStack(spacing: 6) {
                    Text(componentType.defaultName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)

                    Text(componentType.category.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    // Feature badges
                    HStack(spacing: 4) {
                        if componentType.isInteractive {
                            FeatureBadge(text: "Interactive", color: .green)
                        }
                        if !componentType.allowsCustomization {
                            FeatureBadge(text: "System", color: .orange)
                        }
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(.regularMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(componentType.category.color.opacity(0.3), lineWidth: 1)
                    )
            )
            .scaleEffect(isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.8), value: isPressed)
        }
        .buttonStyle(.plain)
        .pressEvents(
            onPress: { isPressed = true },
            onRelease: { isPressed = false }
        )
    }

    @ViewBuilder
    private var componentPreview: some View {
        switch componentType.category {
        case .presentation:
            presentationPreview
        case .navigation:
            navigationPreview
        case .drawing:
            drawingPreview
        case .interactive:
            interactivePreview
        case .status:
            statusPreview
        }
    }

    @ViewBuilder
    private var presentationPreview: some View {
        switch componentType {
        case .mainSlide:
            RoundedRectangle(cornerRadius: 8)
                .fill(.white)
                .overlay(
                    VStack {
                        Rectangle()
                            .fill(.blue.opacity(0.3))
                            .frame(height: 4)
                        Spacer()
                    }
                    .padding(4)
                )
                .frame(width: 50, height: 35)

        case .nextSlidePreview:
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(.white)
                    .frame(width: 20, height: 15)
                RoundedRectangle(cornerRadius: 4)
                    .fill(.gray.opacity(0.3))
                    .frame(width: 20, height: 15)
            }

        case .timer:
            Text("12:34")
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.bold)
                .foregroundColor(componentType.category.color)

        default:
            Image(systemName: componentType.systemImage)
                .font(.title2)
                .foregroundColor(componentType.category.color)
        }
    }

    @ViewBuilder
    private var navigationPreview: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(componentType.category.color.opacity(0.8))
                .frame(width: 20, height: 20)
                .overlay(
                    Image(systemName: "chevron.left")
                        .font(.caption)
                        .foregroundColor(.white)
                )

            Circle()
                .fill(componentType.category.color)
                .frame(width: 24, height: 24)
                .overlay(
                    Image(systemName: "play.fill")
                        .font(.caption)
                        .foregroundColor(.white)
                )

            Circle()
                .fill(componentType.category.color.opacity(0.8))
                .frame(width: 20, height: 20)
                .overlay(
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.white)
                )
        }
    }

    @ViewBuilder
    private var drawingPreview: some View {
        ZStack {
            // Drawing canvas
            RoundedRectangle(cornerRadius: 6)
                .fill(.white)
                .frame(width: 50, height: 35)

            // Scribble
            Path { path in
                path.move(to: CGPoint(x: 10, y: 20))
                path.addCurve(to: CGPoint(x: 40, y: 15),
                             control1: CGPoint(x: 20, y: 10),
                             control2: CGPoint(x: 30, y: 25))
            }
            .stroke(componentType.category.color, lineWidth: 2)

            // Tool icon
            VStack {
                HStack {
                    Spacer()
                    Image(systemName: componentType.systemImage)
                        .font(.caption2)
                        .foregroundColor(componentType.category.color)
                        .padding(2)
                        .background(.white.opacity(0.8), in: Circle())
                }
                Spacer()
            }
        }
    }

    @ViewBuilder
    private var interactivePreview: some View {
        VStack(spacing: 4) {
            Image(systemName: componentType.systemImage)
                .font(.title3)
                .foregroundColor(componentType.category.color)

            // Animated dots
            HStack(spacing: 2) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(componentType.category.color.opacity(0.6))
                        .frame(width: 3, height: 3)
                        .scaleEffect(isPressed ? 1.5 : 1.0)
                        .animation(
                            .easeInOut(duration: 0.5)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.1),
                            value: isPressed
                        )
                }
            }
        }
    }

    @ViewBuilder
    private var statusPreview: some View {
        HStack(spacing: 6) {
            Image(systemName: componentType.systemImage)
                .font(.caption)
                .foregroundColor(componentType.category.color)

            switch componentType {
            case .batteryIndicator:
                Text("85%")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            case .connectionStatus:
                Circle()
                    .fill(.green)
                    .frame(width: 6, height: 6)
            default:
                Text("Status")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct FeatureBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 4))
    }
}

// MARK: - Data Models

struct SnappingGuide: Identifiable {
    let id = UUID()
    let type: GuideType
    let position: CGFloat

    enum GuideType {
        case vertical, horizontal
    }
}

struct LayoutSnapshot {
    let id = UUID()
    let components: [LayoutComponent]
    let timestamp = Date()
}

class SnappingGuideGenerator {
    static func generate(for componentId: UUID, in components: [LayoutComponent], containerSize: CGSize) -> [SnappingGuide] {
        var guides: [SnappingGuide] = []

        guard let targetComponent = components.first(where: { $0.id == componentId }) else {
            return guides
        }

        let targetFrame = targetComponent.frame.denormalize(to: containerSize)
        let otherComponents = components.filter { $0.id != componentId && $0.isVisible }

        for component in otherComponents {
            let frame = component.frame.denormalize(to: containerSize)

            // Vertical alignment guides
            let verticalPositions = [frame.minX, frame.midX, frame.maxX]
            for position in verticalPositions {
                if shouldShowGuide(targetFrame: targetFrame, guidePosition: position, isVertical: true) {
                    guides.append(SnappingGuide(type: .vertical, position: position))
                }
            }

            // Horizontal alignment guides
            let horizontalPositions = [frame.minY, frame.midY, frame.maxY]
            for position in horizontalPositions {
                if shouldShowGuide(targetFrame: targetFrame, guidePosition: position, isVertical: false) {
                    guides.append(SnappingGuide(type: .horizontal, position: position))
                }
            }
        }

        return guides
    }

    static func updateForDrag(componentId: UUID, dragValue: DragGesture.Value, in components: [LayoutComponent], containerSize: CGSize) -> [SnappingGuide] {
        // This would update guides based on current drag position
        return generate(for: componentId, in: components, containerSize: containerSize)
    }

    private static func shouldShowGuide(targetFrame: CGRect, guidePosition: CGFloat, isVertical: Bool) -> Bool {
        let snapDistance: CGFloat = 10

        if isVertical {
            let targetPositions = [targetFrame.minX, targetFrame.midX, targetFrame.maxX]
            return targetPositions.contains { abs($0 - guidePosition) < snapDistance }
        } else {
            let targetPositions = [targetFrame.minY, targetFrame.midY, targetFrame.maxY]
            return targetPositions.contains { abs($0 - guidePosition) < snapDistance }
        }
    }
}

// MARK: - Extensions

extension ComponentType {
    var color: Color {
        return category.color
    }

    var shortName: String {
        switch self {
        // Core Presentation
        case .mainSlide: return "Slide"
        case .nextSlidePreview: return "Next"
        case .notesPanel: return "Notes"
        case .timer: return "Timer"
        case .progressBar: return "Progress"
        case .slideCounter: return "Count"

        // Navigation Controls
        case .nextButton: return "Next"
        case .previousButton: return "Prev"
        case .playPauseButton: return "Play"
        case .jumpToSlideButton: return "Jump"
        case .fullscreenButton: return "Full"

        // Drawing Tools
        case .pencilTool: return "Pencil"
        case .eraserTool: return "Eraser"
        case .highlighterTool: return "Marker"
        case .laserPointer: return "Laser"
        case .drawingPalette: return "Palette"

        // Interactive Tools
        case .zoomControls: return "Zoom"
        case .pageOverview: return "Grid"
        case .bookmarks: return "Marks"
        case .searchBox: return "Search"
        case .menuButton: return "Menu"

        // Status & Info
        case .batteryIndicator: return "Battery"
        case .connectionStatus: return "WiFi"
        case .speakerNotes: return "Speaker"
        case .slideNotes: return "Notes"
        case .audienceView: return "View"
        }
    }

    var description: String {
        switch self {
        // Core Presentation
        case .mainSlide: return "Main presentation display"
        case .nextSlidePreview: return "Preview upcoming slide"
        case .notesPanel: return "Speaker notes and cues"
        case .timer: return "Session timing display"
        case .progressBar: return "Presentation progress"
        case .slideCounter: return "Current slide number"

        // Navigation Controls
        case .nextButton: return "Navigate to next slide"
        case .previousButton: return "Navigate to previous slide"
        case .playPauseButton: return "Control presentation playback"
        case .jumpToSlideButton: return "Jump to specific slide"
        case .fullscreenButton: return "Toggle fullscreen mode"

        // Drawing Tools
        case .pencilTool: return "Draw with Apple Pencil"
        case .eraserTool: return "Erase annotations"
        case .highlighterTool: return "Highlight content"
        case .laserPointer: return "Point and highlight"
        case .drawingPalette: return "Color and tool selection"

        // Interactive Tools
        case .zoomControls: return "Zoom in and out"
        case .pageOverview: return "Slide grid overview"
        case .bookmarks: return "Quick slide bookmarks"
        case .searchBox: return "Search presentation"
        case .menuButton: return "Access additional options"

        // Status & Info
        case .batteryIndicator: return "Device battery level"
        case .connectionStatus: return "Network connection status"
        case .speakerNotes: return "Private speaker notes"
        case .slideNotes: return "Slide-specific notes"
        case .audienceView: return "Audience perspective view"
        }
    }

    var defaultSize: CGSize {
        switch self {
        // Core Presentation (larger components)
        case .mainSlide: return CGSize(width: 0.6, height: 0.7)
        case .nextSlidePreview: return CGSize(width: 0.25, height: 0.2)
        case .notesPanel: return CGSize(width: 0.35, height: 0.4)
        case .progressBar: return CGSize(width: 0.8, height: 0.03)

        // Navigation Controls (medium buttons)
        case .nextButton, .previousButton, .playPauseButton: return CGSize(width: 0.08, height: 0.08)
        case .jumpToSlideButton, .fullscreenButton: return CGSize(width: 0.06, height: 0.06)

        // Drawing Tools (compact tools)
        case .pencilTool, .eraserTool, .highlighterTool, .laserPointer: return CGSize(width: 0.05, height: 0.05)
        case .drawingPalette: return CGSize(width: 0.12, height: 0.25)

        // Interactive Tools (varied sizes)
        case .zoomControls: return CGSize(width: 0.08, height: 0.15)
        case .pageOverview: return CGSize(width: 0.15, height: 0.12)
        case .bookmarks: return CGSize(width: 0.08, height: 0.2)
        case .searchBox: return CGSize(width: 0.2, height: 0.05)
        case .menuButton: return CGSize(width: 0.05, height: 0.05)

        // Status & Info (small indicators)
        case .timer, .slideCounter: return CGSize(width: 0.12, height: 0.06)
        case .batteryIndicator, .connectionStatus: return CGSize(width: 0.08, height: 0.04)
        case .speakerNotes, .slideNotes: return CGSize(width: 0.25, height: 0.15)
        case .audienceView: return CGSize(width: 0.2, height: 0.15)
        }
    }
}

extension NormalizedRect {
    func denormalize(to size: CGSize) -> CGRect {
        CGRect(
            x: x * size.width,
            y: y * size.height,
            width: width * size.width,
            height: height * size.height
        )
    }

    func normalize(to size: CGSize) -> NormalizedRect {
        NormalizedRect(
            x: minX / size.width,
            y: minY / size.height,
            width: width / size.width,
            height: height / size.height
        )
    }
}

// MARK: - Preview Component View
struct PreviewComponentView: View {
    let component: LayoutComponent
    let containerSize: CGSize

    var body: some View {
        let frame = component.frame.denormalize(to: containerSize)

        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(componentBackgroundColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.gray.opacity(0.3), lineWidth: 1)
                )
                .overlay(previewContent)
        }
        .frame(width: frame.width, height: frame.height)
        .position(x: frame.midX, y: frame.midY)
    }

    @ViewBuilder
    private var previewContent: some View {
        switch component.componentType {
        case .mainSlide:
            VStack {
                Rectangle()
                    .fill(.white)
                    .frame(height: 20)
                    .overlay(
                        Text("Sample Slide Content")
                            .font(.caption)
                            .foregroundColor(.black)
                    )
                Spacer()
            }
            .padding(8)

        case .nextSlidePreview:
            VStack {
                Rectangle()
                    .fill(.gray.opacity(0.3))
                    .frame(height: 15)
                    .overlay(
                        Text("Next Slide")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    )
                Spacer()
            }
            .padding(4)

        case .notesPanel:
            VStack(alignment: .leading, spacing: 2) {
                Text("Notes")
                    .font(.caption)
                    .fontWeight(.bold)
                ForEach(0..<3) { _ in
                    Rectangle()
                        .fill(.gray.opacity(0.2))
                        .frame(height: 8)
                }
                Spacer()
            }
            .padding(4)

        case .timer:
            Text("12:34")
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.bold)

        case .progressBar:
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(.gray.opacity(0.3))
                    Rectangle()
                        .fill(.blue)
                        .frame(width: geo.size.width * 0.4)
                }
            }
            .frame(height: 4)

        case .slideCounter:
            Text("3 / 15")
                .font(.caption)
                .fontWeight(.medium)

        // Navigation Controls
        case .nextButton, .previousButton, .playPauseButton:
            Image(systemName: component.componentType.systemImage)
                .font(.caption)
                .foregroundColor(.white)
        case .jumpToSlideButton, .fullscreenButton:
            Image(systemName: component.componentType.systemImage)
                .font(.caption2)
                .foregroundColor(.white)

        // Drawing Tools
        case .pencilTool, .eraserTool, .highlighterTool, .laserPointer:
            Image(systemName: component.componentType.systemImage)
                .font(.caption)
                .foregroundColor(.white)
        case .drawingPalette:
            VStack(spacing: 1) {
                ForEach(0..<3) { _ in
                    Rectangle()
                        .fill(.white.opacity(0.6))
                        .frame(height: 2)
                }
            }

        // Interactive Tools
        case .zoomControls:
            VStack(spacing: 2) {
                Image(systemName: "plus")
                    .font(.caption2)
                Image(systemName: "minus")
                    .font(.caption2)
            }
            .foregroundColor(.white)
        case .pageOverview:
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 1) {
                ForEach(0..<4) { _ in
                    Rectangle()
                        .fill(.white.opacity(0.6))
                        .frame(height: 3)
                }
            }
        case .bookmarks:
            VStack(spacing: 1) {
                ForEach(0..<3) { _ in
                    HStack {
                        Circle()
                            .fill(.white.opacity(0.6))
                            .frame(width: 2, height: 2)
                        Rectangle()
                            .fill(.white.opacity(0.4))
                            .frame(height: 1)
                    }
                }
            }
        case .searchBox:
            HStack {
                Image(systemName: "magnifyingglass")
                    .font(.caption2)
                Text("Search")
                    .font(.caption2)
            }
            .foregroundColor(.white.opacity(0.6))
        case .menuButton:
            Image(systemName: "line.3.horizontal")
                .font(.caption)
                .foregroundColor(.white)

        // Status & Info
        case .batteryIndicator:
            HStack(spacing: 2) {
                Image(systemName: "battery.100")
                    .font(.caption2)
                Text("85%")
                    .font(.caption2)
            }
            .foregroundColor(.green)
        case .connectionStatus:
            HStack(spacing: 2) {
                Circle()
                    .fill(.green)
                    .frame(width: 3, height: 3)
                Text("OK")
                    .font(.caption2)
            }
            .foregroundColor(.white)
        case .speakerNotes, .slideNotes:
            VStack(alignment: .leading, spacing: 1) {
                Text("Notes")
                    .font(.caption2)
                    .fontWeight(.bold)
                ForEach(0..<2) { _ in
                    Rectangle()
                        .fill(.white.opacity(0.4))
                        .frame(height: 2)
                }
            }
            .foregroundColor(.white)
        case .audienceView:
            VStack(spacing: 2) {
                Image(systemName: "eye")
                    .font(.caption2)
                Text("View")
                    .font(.caption2)
            }
            .foregroundColor(.white.opacity(0.6))
        }
    }

    private var componentBackgroundColor: Color {
        switch component.componentType {
        case .mainSlide: return .blue.opacity(0.1)
        case .nextSlidePreview: return .green.opacity(0.1)
        case .notesPanel: return .orange.opacity(0.1)
        case .timer: return .purple.opacity(0.1)
        case .progressBar: return .red.opacity(0.1)
        case .slideCounter: return .cyan.opacity(0.1)
        case .nextButton, .previousButton, .playPauseButton, .jumpToSlideButton, .fullscreenButton:
            return .green.opacity(0.1)
        case .pencilTool, .eraserTool, .highlighterTool, .laserPointer, .drawingPalette:
            return .orange.opacity(0.1)
        case .zoomControls, .pageOverview, .bookmarks, .searchBox, .menuButton:
            return .purple.opacity(0.1)
        case .batteryIndicator, .connectionStatus, .speakerNotes, .slideNotes, .audienceView:
            return .gray.opacity(0.1)
        }
    }
}

#Preview {
    LayoutCustomizationView()
        .environmentObject(LayoutManager.shared)
}

// MARK: - Template Button Component

struct TemplateButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: {
            HapticFeedback.selection()
            action()
        }) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.blue)

                VStack(spacing: 2) {
                    Text(title)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color(.systemGray4), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}
