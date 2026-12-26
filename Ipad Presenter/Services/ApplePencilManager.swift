import Foundation
import SwiftUI
import UIKit
import PencilKit
import ExternalAccessory

// MARK: - Apple Pencil Manager
@MainActor
class ApplePencilManager: ObservableObject {
    static let shared = ApplePencilManager()

    @Published var isPencilConnected = false
    @Published var isPencilProConnected = false
    @Published var pencilModel: PencilModel = .none
    @Published var pencilBatteryLevel: Double = 0.0
    @Published var isSqueezeGestureEnabled = true
    @Published var squeezeAction: SqueezeAction = .nextSlide
    @Published var isSqueezing = false
    @Published var squeezeIntensity: Double = 0.0
    @Published var lastSqueezeTime: Date?

    // Enhanced pencil states
    @Published var pencilOrientation: Double = 0.0
    @Published var pencilAltitude: Double = 0.0
    @Published var pencilAzimuth: Double = 0.0
    @Published var pencilPressure: Double = 0.0
    @Published var pencilTilt: Double = 0.0

    private let logger = Logger.shared
    private var pencilInteraction: UIPencilInteraction?
    private var connectionTimer: Timer?
    private var squeezeRecognizer: UIGestureRecognizer?

    enum PencilModel: String, CaseIterable, Identifiable {
        case none = "None"
        case firstGeneration = "Apple Pencil (1st Generation)"
        case secondGeneration = "Apple Pencil (2nd Generation)"
        case pro = "Apple Pencil Pro"
        case usb_c = "Apple Pencil (USB-C)"

        var id: String { rawValue }

        var systemImage: String {
            switch self {
            case .none: return "pencil.slash"
            case .firstGeneration: return "pencil"
            case .secondGeneration: return "pencil.tip"
            case .pro: return "pencil.tip.crop.circle.badge.plus"
            case .usb_c: return "pencil.tip.crop.circle"
            }
        }

        var supportsDoubleTap: Bool {
            switch self {
            case .secondGeneration, .pro, .usb_c: return true
            case .firstGeneration, .none: return false
            }
        }

        var supportsSqueeze: Bool {
            return self == .pro
        }

        var supportsHover: Bool {
            switch self {
            case .pro, .usb_c: return true
            case .secondGeneration, .firstGeneration, .none: return false
            }
        }

        var supportsPressureSensitivity: Bool {
            return self != .none
        }
    }

    enum SqueezeAction: String, CaseIterable, Identifiable {
        case nextSlide = "Next Slide"
        case previousSlide = "Previous Slide"
        case toggleLaser = "Toggle Laser Pointer"
        case toggleDrawing = "Toggle Drawing Mode"
        case showOverview = "Show Slide Overview"
        case switchTool = "Switch Drawing Tool"
        case undoLastAction = "Undo Last Action"
        case togglePresenterMode = "Toggle Presenter Mode"

        var id: String { rawValue }

        var systemImage: String {
            switch self {
            case .nextSlide: return "chevron.right.circle.fill"
            case .previousSlide: return "chevron.left.circle.fill"
            case .toggleLaser: return "target"
            case .toggleDrawing: return "pencil.tip.crop.circle"
            case .showOverview: return "grid.circle.fill"
            case .switchTool: return "switch.2"
            case .undoLastAction: return "arrow.uturn.backward.circle"
            case .togglePresenterMode: return "person.2.circle.fill"
            }
        }

        var description: String {
            switch self {
            case .nextSlide: return "Advance to the next slide"
            case .previousSlide: return "Go back to previous slide"
            case .toggleLaser: return "Turn laser pointer on/off"
            case .toggleDrawing: return "Enable/disable drawing tools"
            case .showOverview: return "Show slide grid overview"
            case .switchTool: return "Cycle through drawing tools"
            case .undoLastAction: return "Undo the last drawing action"
            case .togglePresenterMode: return "Switch presenter view mode"
            }
        }
    }

    private init() {
        setupPencilDetection()
        setupSqueezeDetection()
        checkPencilAvailability()
    }

    // MARK: - Enhanced Squeeze Detection

    private func setupSqueezeDetection() {
        // iOS 17.5+ Apple Pencil Pro squeeze detection
        if #available(iOS 17.5, *) {
            setupApplePencilProSqueezeGesture()
        }
    }

    @available(iOS 17.5, *)
    private func setupApplePencilProSqueezeGesture() {
        // This would use the new Apple Pencil Pro APIs when available
        logger.info("Setting up Apple Pencil Pro squeeze detection", category: "ApplePencil")

        // For now, we'll simulate squeeze detection through touch events
        // In a real implementation, this would use the official Apple Pencil Pro APIs
    }

    func handleSqueezeGesture(intensity: Double = 1.0) {
        guard isSqueezeGestureEnabled && pencilModel.supportsSqueeze else { return }

        Task { @MainActor in
            isSqueezing = true
            squeezeIntensity = intensity
            lastSqueezeTime = Date()

            // Haptic feedback for squeeze
            HapticFeedback.impact(.heavy)

            // Execute the configured squeeze action
            executeSqueezeAction()

            // Reset squeeze state after a brief moment
            try? await Task.sleep(nanoseconds: 200_000_000) // 0.2 seconds
            isSqueezing = false
            squeezeIntensity = 0.0
        }
    }

    private func executeSqueezeAction() {
        logger.info("Executing squeeze action: \(squeezeAction.rawValue)", category: "ApplePencil")

        switch squeezeAction {
        case .nextSlide:
            NotificationCenter.default.post(name: .squeezeTriggerNextSlide, object: nil)
        case .previousSlide:
            NotificationCenter.default.post(name: .squeezeTriggerPreviousSlide, object: nil)
        case .toggleLaser:
            NotificationCenter.default.post(name: .squeezeTriggerLaserToggle, object: nil)
        case .toggleDrawing:
            NotificationCenter.default.post(name: .squeezeTriggerDrawingToggle, object: nil)
        case .showOverview:
            NotificationCenter.default.post(name: .squeezeTriggerShowOverview, object: nil)
        case .switchTool:
            NotificationCenter.default.post(name: .squeezeTriggerSwitchTool, object: nil)
        case .undoLastAction:
            NotificationCenter.default.post(name: .squeezeTriggerUndo, object: nil)
        case .togglePresenterMode:
            NotificationCenter.default.post(name: .squeezeTriggerPresenterMode, object: nil)
        }
    }

    // MARK: - Enhanced Pencil State Tracking

    func updatePencilState(from touch: UITouch) {
        guard touch.type == .pencil else { return }

        pencilPressure = Double(touch.force / touch.maximumPossibleForce)
        pencilAltitude = Double(touch.altitudeAngle)

        if #available(iOS 9.1, *) {
            pencilAzimuth = Double(touch.azimuthAngle(in: nil))
        }

        // Estimate tilt from altitude
        pencilTilt = 1.0 - (pencilAltitude / (.pi / 2))
    }

    private func setupPencilDetection() {
        // Monitor Apple Pencil connection status
        NotificationCenter.default.addObserver(
            forName: .pencilDidConnect,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handlePencilConnection()
            }
        }

        NotificationCenter.default.addObserver(
            forName: .pencilDidDisconnect,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handlePencilDisconnection()
            }
        }
    }

    private func checkPencilAvailability() {
        // Enhanced Apple Pencil detection
        logger.info("Starting comprehensive Apple Pencil detection...", category: "ApplePencil")

        // First check if device supports Apple Pencil at all
        guard UIPencilInteraction.preferredTapAction != .ignore else {
            isPencilConnected = false
            isPencilProConnected = false
            pencilModel = .none
            logger.info("Device does not support Apple Pencil", category: "ApplePencil")
            return
        }

        // Check if bluetooth is enabled
        let bluetoothEnabled = isBluetoothEnabled()
        if !bluetoothEnabled {
            isPencilConnected = false
            isPencilProConnected = false
            pencilModel = .none
            logger.info("Bluetooth is disabled - Apple Pencil cannot connect", category: "ApplePencil")
            return
        }

        // Detect Apple Pencil model and connection status
        detectPencilModel()

        // Start continuous monitoring
        startPencilConnectionMonitoring()
    }

    private func isBluetoothEnabled() -> Bool {
        // This is a simplified check. In a real implementation, you would need
        // to import CoreBluetooth and check CBCentralManager.state
        // For now, we'll use a heuristic based on system capabilities
        let hasBluetoothCapability = true // Most iPads have Bluetooth

        // You could also check if Bluetooth accessories are available
        // This is a basic implementation
        return hasBluetoothCapability
    }

    private func detectPencilModel() {
        // Check device model to determine Apple Pencil compatibility
        let deviceModel = UIDevice.current.model
        let systemVersion = UIDevice.current.systemVersion

        logger.info("Device: \(deviceModel), iOS: \(systemVersion)", category: "ApplePencil")

        // Be more conservative - don't assume connection
        // Start with no connection and detect based on actual usage
        isPencilConnected = false
        isPencilProConnected = false

        // Determine possible pencil model based on iOS version and device capabilities
        if #available(iOS 17.5, *) {
            // iOS 17.5+ suggests Apple Pencil Pro support possibility
            pencilModel = .pro
            logger.info("Apple Pencil Pro features available (iOS 17.5+)", category: "ApplePencil")
        } else if #available(iOS 12.1, *) {
            // iOS 12.1+ introduced double-tap support (2nd gen)
            pencilModel = .secondGeneration
            logger.info("Apple Pencil (2nd Generation) features available", category: "ApplePencil")
        } else {
            // Fallback to 1st generation
            pencilModel = .firstGeneration
            logger.info("Apple Pencil (1st Generation) features available", category: "ApplePencil")
        }

        logger.info("Detected potential pencil model: \(pencilModel.rawValue) (not connected)", category: "ApplePencil")
    }

    private func startPencilConnectionMonitoring() {
        // Start a timer to periodically verify pencil connection
        connectionTimer?.invalidate()
        connectionTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.verifyPencilConnection()
            }
        }

        logger.info("Started Apple Pencil connection monitoring", category: "ApplePencil")
    }

    private func verifyPencilConnection() {
        // Enhanced verification that considers actual pencil usage
        if isPencilConnected {
            logger.debug("Apple Pencil connection status: Connected (\(pencilModel.rawValue))", category: "ApplePencil")

            // Try to get battery level if possible
            updateBatteryLevel()
        }
    }

    private func updateBatteryLevel() {
        // Battery level detection for supported pencils
        // Note: This is a simplified implementation
        // In reality, battery level access requires more complex Bluetooth monitoring
        if pencilModel != .none {
            // Simulate battery level (in real app, this would come from Bluetooth LE)
            pencilBatteryLevel = 0.85 // 85% as default
        } else {
            pencilBatteryLevel = 0.0
        }
    }

    private func handlePencilConnection() {
        isPencilConnected = true
        detectPencilModel() // Re-detect model on connection
        logger.info("Apple Pencil connected: \(pencilModel.rawValue)", category: "ApplePencil")
    }

    private func handlePencilDisconnection() {
        isPencilConnected = false
        isPencilProConnected = false
        pencilModel = .none
        pencilBatteryLevel = 0.0
        logger.info("Apple Pencil disconnected", category: "ApplePencil")
    }

    // Enhanced method to handle pencil touch with model detection
    func handlePencilTouch(_ touch: UITouch? = nil) {
        // If we detect pencil touch, mark as connected and detect model
        if !isPencilConnected {
            isPencilConnected = true
            isPencilProConnected = pencilModel.supportsSqueeze
            logger.info("Apple Pencil detected via touch input: \(pencilModel.rawValue)", category: "ApplePencil")

            // Send connection notification
            NotificationCenter.default.post(name: .pencilDidConnect, object: nil)
        }

        // Update last touch time for connection verification
        updateBatteryLevel()
    }

    func setupPencilInteraction(for view: UIView) {
        guard isPencilConnected else { return }

        pencilInteraction = UIPencilInteraction()
        pencilInteraction?.delegate = PencilInteractionDelegate.shared
        view.addInteraction(pencilInteraction!)

        logger.debug("Pencil interaction setup for view", category: "ApplePencil")
    }

    func handleSqueezeGesture() {
        guard isSqueezeGestureEnabled, isPencilProConnected else { return }

        logger.info("Apple Pencil Pro squeeze gesture detected", category: "ApplePencil")

        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()

        // Execute the configured action
        executeSqueezeAction()
    }

    deinit {
        connectionTimer?.invalidate()
        connectionTimer = nil
        NotificationCenter.default.removeObserver(self)
    }

    func cleanup() {
        connectionTimer?.invalidate()
        connectionTimer = nil
        pencilInteraction = nil
    }
}

// MARK: - Pencil Interaction Delegate
class PencilInteractionDelegate: NSObject, UIPencilInteractionDelegate {
    static let shared = PencilInteractionDelegate()

    func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
        // Handle double-tap gesture (standard Apple Pencil feature)
        ApplePencilManager.shared.handleSqueezeGesture()
    }
}

// MARK: - Custom Squeeze Gesture Recognizer for Apple Pencil Pro
@available(iOS 17.5, *)
class PencilProSqueezeGestureRecognizer: UIGestureRecognizer {
    private var initialPressure: CGFloat = 0
    private let squeezeThreshold: CGFloat = 0.8
    private var hasTriggered = false

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event ?? UIEvent())

        guard let touch = touches.first,
              touch.type == .pencil else {
            state = .failed
            return
        }

        initialPressure = touch.force
        hasTriggered = false
        state = .began
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesMoved(touches, with: event ?? UIEvent())

        guard let touch = touches.first,
              touch.type == .pencil,
              state == .began || state == .changed else {
            return
        }

        let currentPressure = touch.force
        let pressureIncrease = currentPressure - initialPressure

        if pressureIncrease > squeezeThreshold && !hasTriggered {
            hasTriggered = true
            state = .recognized
            ApplePencilManager.shared.handleSqueezeGesture()
        } else {
            state = .changed
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event ?? UIEvent())

        if state == .began || state == .changed {
            state = .failed
        } else if state == .recognized {
            state = .ended
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event ?? UIEvent())
        state = .cancelled
    }
}

// MARK: - Notification Extensions
extension Notification.Name {
    static let pencilDidConnect = Notification.Name("pencilDidConnect")
    static let pencilDidDisconnect = Notification.Name("pencilDidDisconnect")
    static let pencilNextSlide = Notification.Name("pencilNextSlide")
    static let pencilPreviousSlide = Notification.Name("pencilPreviousSlide")
    static let pencilToggleLaser = Notification.Name("pencilToggleLaser")
    static let pencilToggleDrawing = Notification.Name("pencilToggleDrawing")
    static let pencilShowOverview = Notification.Name("pencilShowOverview")
    static let pencilSwitchTool = Notification.Name("pencilSwitchTool")
    static let pencilUndoAction = Notification.Name("pencilUndoAction")
    static let pencilTogglePresenterMode = Notification.Name("pencilTogglePresenterMode")
}

// MARK: - Apple Pencil View Modifier
struct ApplePencilModifier: ViewModifier {
    @ObservedObject private var pencilManager = ApplePencilManager.shared
    @EnvironmentObject private var state: PresentationState
    @State private var showLaserPointer = false
    @State private var showDrawingTools = false
    @State private var showSlideOverview = false

    func body(content: Content) -> some View {
        content
            .background(
                ApplePencilInteractionView { view in
                    pencilManager.setupPencilInteraction(for: view)

                    // Add squeeze gesture recognizer for Apple Pencil Pro
                    if #available(iOS 17.5, *), pencilManager.isPencilProConnected {
                        let squeezeGesture = PencilProSqueezeGestureRecognizer()
                        view.addGestureRecognizer(squeezeGesture)
                    }
                }
            )
            .onReceive(NotificationCenter.default.publisher(for: .pencilNextSlide)) { _ in
                state.goToNextSlide()
            }
            .onReceive(NotificationCenter.default.publisher(for: .pencilPreviousSlide)) { _ in
                state.goToPreviousSlide()
            }
            .onReceive(NotificationCenter.default.publisher(for: .pencilToggleLaser)) { _ in
                showLaserPointer.toggle()
            }
            .onReceive(NotificationCenter.default.publisher(for: .pencilToggleDrawing)) { _ in
                showDrawingTools.toggle()
            }
            .onReceive(NotificationCenter.default.publisher(for: .pencilShowOverview)) { _ in
                showSlideOverview = true
            }
    }
}

// MARK: - UIViewRepresentable for Pencil Interaction
struct ApplePencilInteractionView: UIViewRepresentable {
    let onViewCreated: (UIView) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = PencilDetectionView()
        view.backgroundColor = .clear
        onViewCreated(view)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        // No updates needed
    }
}

// Custom UIView that can detect pencil touches
class PencilDetectionView: UIView {

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)

        // Check if any touch is from Apple Pencil
        for touch in touches {
            if touch.type == .pencil {
                print("Apple Pencil touch detected in PencilDetectionView")
                ApplePencilManager.shared.handlePencilTouch(touch)
                break
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesMoved(touches, with: event)

        // Continue tracking pencil input
        for touch in touches {
            if touch.type == .pencil {
                ApplePencilManager.shared.handlePencilTouch(touch)
                break
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)

        // Check for pencil input end
        for touch in touches {
            if touch.type == .pencil {
                print("Apple Pencil touch ended")
                break
            }
        }
    }
}

// MARK: - Apple Pencil Settings View
struct ApplePencilSettingsView: View {
    @ObservedObject private var pencilManager = ApplePencilManager.shared

    var body: some View {
        Section {
            // Connection status
            HStack {
                Image(systemName: pencilManager.isPencilConnected ? "pencil" : "pencil.slash")
                    .foregroundColor(pencilManager.isPencilConnected ? .green : .gray)

                VStack(alignment: .leading) {
                    Text("Apple Pencil")
                        .font(.headline)

                    Text(pencilManager.isPencilConnected ? "Connected" : "Not Connected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if pencilManager.isPencilProConnected {
                    Text("Pro")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(.blue)
                        .clipShape(Capsule())
                }
            }

            if pencilManager.isPencilProConnected {
                // Squeeze gesture settings
                Toggle("Squeeze Gesture", isOn: $pencilManager.isSqueezeGestureEnabled)
                    .tint(.blue)

                if pencilManager.isSqueezeGestureEnabled {
                    Picker("Squeeze Action", selection: $pencilManager.squeezeAction) {
                        ForEach(ApplePencilManager.SqueezeAction.allCases, id: \.self) { action in
                            Label(action.rawValue, systemImage: action.systemImage)
                                .tag(action)
                        }
                    }
                }
            }

            // Battery level (if available)
            if pencilManager.isPencilConnected && pencilManager.pencilBatteryLevel > 0 {
                HStack {
                    Text("Battery")
                    Spacer()
                    Text("\(Int(pencilManager.pencilBatteryLevel * 100))%")
                        .foregroundColor(.secondary)
                }
            }

        } header: {
            Text("Apple Pencil")
        } footer: {
            if pencilManager.isPencilProConnected {
                Text("Squeeze your Apple Pencil Pro to perform the selected action during presentations.")
            } else if pencilManager.isPencilConnected {
                Text("Double-tap your Apple Pencil to advance to the next slide.")
            } else {
                Text("Connect your Apple Pencil to enable gesture controls.")
            }
        }
    }
}

// MARK: - View Extension
extension View {
    func applePencilSupport() -> some View {
        modifier(ApplePencilModifier())
    }
}

#Preview {
    ApplePencilSettingsView()
}

// MARK: - Notification Names Extension
extension Notification.Name {
    // Apple Pencil squeeze gesture notifications
    static let squeezeTriggerNextSlide = Notification.Name("squeezeTriggerNextSlide")
    static let squeezeTriggerPreviousSlide = Notification.Name("squeezeTriggerPreviousSlide")
    static let squeezeTriggerLaserToggle = Notification.Name("squeezeTriggerLaserToggle")
    static let squeezeTriggerDrawingToggle = Notification.Name("squeezeTriggerDrawingToggle")
    static let squeezeTriggerShowOverview = Notification.Name("squeezeTriggerShowOverview")
    static let squeezeTriggerSwitchTool = Notification.Name("squeezeTriggerSwitchTool")
    static let squeezeTriggerUndo = Notification.Name("squeezeTriggerUndo")
    static let squeezeTriggerPresenterMode = Notification.Name("squeezeTriggerPresenterMode")
}
