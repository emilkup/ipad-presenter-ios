import SwiftUI
import PencilKit

struct EnhancedDrawingToolsView: View {
    @ObservedObject private var pencilManager = ApplePencilManager.shared
    @State private var selectedTool: DrawingTool = .pencil
    @State private var selectedColor: Color = .black
    @State private var strokeWidth: Double = 2.0
    @State private var isEraserMode = false
    @State private var showingColorPicker = false
    @State private var showingSqueezeSettings = false

    let onToolChanged: (DrawingTool) -> Void
    let onColorChanged: (Color) -> Void
    let onStrokeWidthChanged: (Double) -> Void

    var body: some View {
        VStack(spacing: 16) {
            // Apple Pencil Pro status
            if pencilManager.pencilModel.supportsSqueeze {
                applePencilProStatus
            }

            // Drawing tools palette
            drawingToolsPalette

            // Color selection
            colorPalette

            // Stroke width control
            strokeWidthControl

            // Advanced settings
            advancedSettings
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerSwitchTool)) { _ in
            switchToNextTool()
        }
        .onReceive(NotificationCenter.default.publisher(for: .squeezeTriggerDrawingToggle)) { _ in
            toggleDrawingMode()
        }
    }

    private var applePencilProStatus: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "pencil.tip.crop.circle.badge.plus")
                    .foregroundColor(.blue)

                Text("Apple Pencil Pro")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                if pencilManager.isSqueezing {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(.blue)
                            .frame(width: 8, height: 8)
                            .scaleEffect(pencilManager.isSqueezing ? 1.5 : 1.0)
                            .animation(.easeInOut(duration: 0.3).repeatForever(autoreverses: true), value: pencilManager.isSqueezing)

                        Text("Squeezing")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }

            // Squeeze gesture settings
            HStack {
                Text("Squeeze Action:")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Button(action: { showingSqueezeSettings = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: pencilManager.squeezeAction.systemImage)
                        Text(pencilManager.squeezeAction.rawValue)
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                }
            }

            // Real-time pencil metrics
            if pencilManager.isPencilConnected {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pressure")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        ProgressView(value: pencilManager.pencilPressure)
                            .frame(width: 60)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tilt")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        ProgressView(value: pencilManager.pencilTilt)
                            .frame(width: 60)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Battery")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        ProgressView(value: pencilManager.pencilBatteryLevel)
                            .frame(width: 60)
                    }
                }
                .font(.caption2)
            }
        }
        .padding()
        .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
        .sheet(isPresented: $showingSqueezeSettings) {
            SqueezeGestureSettingsView()
        }
    }

    private var drawingToolsPalette: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Drawing Tools")
                .font(.headline)
                .fontWeight(.semibold)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                ForEach(DrawingTool.allCases) { tool in
                    DrawingToolButton(
                        tool: tool,
                        isSelected: selectedTool == tool,
                        onTap: {
                            selectedTool = tool
                            onToolChanged(tool)
                            HapticFeedback.selection()
                        }
                    )
                }
            }
        }
    }

    private var colorPalette: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Colors")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Button(action: { showingColorPicker = true }) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.blue)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 8) {
                ForEach(DrawingColor.presetColors, id: \.self) { color in
                    ColorButton(
                        color: color,
                        isSelected: selectedColor == color,
                        onTap: {
                            selectedColor = color
                            onColorChanged(color)
                            HapticFeedback.selection()
                        }
                    )
                }
            }
        }
        .sheet(isPresented: $showingColorPicker) {
            ColorPicker("Custom Color", selection: $selectedColor)
                .presentationDetents([.medium])
        }
    }

    private var strokeWidthControl: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Stroke Width")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Text("\(Int(strokeWidth))pt")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 16) {
                Text("1")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Slider(value: $strokeWidth, in: 1...20, step: 1) { editing in
                    if !editing {
                        onStrokeWidthChanged(strokeWidth)
                        HapticFeedback.selection()
                    }
                }

                Text("20")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Visual stroke preview
            HStack {
                Spacer()
                RoundedRectangle(cornerRadius: strokeWidth / 2)
                    .fill(selectedColor)
                    .frame(width: 40, height: strokeWidth)
                Spacer()
            }
        }
    }

    private var advancedSettings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Advanced")
                .font(.headline)
                .fontWeight(.semibold)

            VStack(spacing: 8) {
                Toggle("Pressure Sensitivity", isOn: .constant(pencilManager.pencilModel.supportsPressureSensitivity))
                    .disabled(!pencilManager.pencilModel.supportsPressureSensitivity)

                Toggle("Hover Preview", isOn: .constant(pencilManager.pencilModel.supportsHover))
                    .disabled(!pencilManager.pencilModel.supportsHover)

                if pencilManager.pencilModel.supportsSqueeze {
                    Toggle("Squeeze Gestures", isOn: $pencilManager.isSqueezeGestureEnabled)
                }
            }
            .font(.subheadline)
        }
    }

    private func switchToNextTool() {
        let tools = DrawingTool.allCases
        if let currentIndex = tools.firstIndex(of: selectedTool) {
            let nextIndex = (currentIndex + 1) % tools.count
            selectedTool = tools[nextIndex]
            onToolChanged(selectedTool)
            HapticFeedback.impact(.medium)
        }
    }

    private func toggleDrawingMode() {
        isEraserMode.toggle()
        selectedTool = isEraserMode ? .eraser : .pencil
        onToolChanged(selectedTool)
        HapticFeedback.impact(.light)
    }
}

// MARK: - Supporting Views

struct DrawingToolButton: View {
    let tool: DrawingTool
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                Image(systemName: tool.systemImage)
                    .font(.title2)
                    .foregroundColor(isSelected ? .white : tool.color)

                Text(tool.rawValue)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(1)
            }
            .frame(width: 60, height: 60)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? tool.color : .clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(tool.color, lineWidth: isSelected ? 0 : 1.5)
                    )
            )
        }
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

struct ColorButton: View {
    let color: Color
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Circle()
                .fill(color)
                .frame(width: 30, height: 30)
                .overlay(
                    Circle()
                        .strokeBorder(.white, lineWidth: isSelected ? 3 : 0)
                )
                .overlay(
                    Circle()
                        .strokeBorder(.black.opacity(0.2), lineWidth: 1)
                )
        }
        .scaleEffect(isSelected ? 1.2 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

struct SqueezeGestureSettingsView: View {
    @ObservedObject private var pencilManager = ApplePencilManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 12) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)

                    Text("Squeeze Gestures")
                        .font(.title)
                        .fontWeight(.bold)

                    Text("Configure what happens when you squeeze your Apple Pencil Pro")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Action selection
                VStack(alignment: .leading, spacing: 16) {
                    Text("Squeeze Action")
                        .font(.headline)
                        .fontWeight(.semibold)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                        ForEach(ApplePencilManager.SqueezeAction.allCases) { action in
                            SqueezeActionCard(
                                action: action,
                                isSelected: pencilManager.squeezeAction == action,
                                onTap: {
                                    pencilManager.squeezeAction = action
                                    HapticFeedback.selection()
                                }
                            )
                        }
                    }
                }

                Spacer()

                // Test button
                Button(action: testSqueezeGesture) {
                    Label("Test Squeeze Gesture", systemImage: "hand.tap")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.blue, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
            .navigationTitle("Squeeze Settings")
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

    private func testSqueezeGesture() {
        pencilManager.handleSqueezeGesture(intensity: 1.0)
    }
}

struct SqueezeActionCard: View {
    let action: ApplePencilManager.SqueezeAction
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                Image(systemName: action.systemImage)
                    .font(.title2)
                    .foregroundColor(isSelected ? .white : .blue)

                VStack(spacing: 4) {
                    Text(action.rawValue)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(isSelected ? .white : .primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)

                    Text(action.description)
                        .font(.caption)
                        .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
                        .lineLimit(3)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, minHeight: 120)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? .blue : .clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(.blue, lineWidth: isSelected ? 0 : 1.5)
                    )
            )
        }
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

// MARK: - Data Models

enum DrawingTool: String, CaseIterable, Identifiable {
    case pencil = "Pencil"
    case pen = "Pen"
    case marker = "Marker"
    case highlighter = "Highlighter"
    case eraser = "Eraser"
    case ruler = "Ruler"
    case lasso = "Lasso"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .pencil: return "pencil.tip"
        case .pen: return "pen.tip"
        case .marker: return "paintbrush.pointed"
        case .highlighter: return "highlighter"
        case .eraser: return "eraser"
        case .ruler: return "ruler"
        case .lasso: return "lasso"
        }
    }

    var color: Color {
        switch self {
        case .pencil: return .gray
        case .pen: return .blue
        case .marker: return .purple
        case .highlighter: return .yellow
        case .eraser: return .pink
        case .ruler: return .orange
        case .lasso: return .green
        }
    }
}

struct DrawingColor {
    static let presetColors: [Color] = [
        .black, .white, .gray, .red,
        .orange, .yellow, .green, .blue,
        .purple, .pink, .brown, .cyan
    ]
}

#Preview {
    EnhancedDrawingToolsView(
        onToolChanged: { _ in },
        onColorChanged: { _ in },
        onStrokeWidthChanged: { _ in }
    )
}
