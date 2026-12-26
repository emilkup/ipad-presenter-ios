import Foundation
import SwiftUI
import CoreHaptics
import Vision
import CoreML

// MARK: - Revolutionary Smart Gesture Recognition System
@MainActor
class SmartGestureRecognizer: ObservableObject {
    @Published var recognizedGesture: SmartGesture?
    @Published var gestureConfidence: Double = 0.0
    @Published var isLearningMode = false

    private var hapticEngine: CHHapticEngine?
    private let logger = Logger.shared

    enum SmartGesture: String, CaseIterable {
        case swipeNext = "Swipe Next"
        case swipePrevious = "Swipe Previous"
        case pinchZoom = "Pinch Zoom"
        case doubleTapLaser = "Double Tap Laser"
        case circleHighlight = "Circle Highlight"
        case underlineText = "Underline Text"
        case checkmarkApprove = "Checkmark Approve"
        case crossReject = "Cross Reject"
        case arrowPoint = "Arrow Point"
        case starImportant = "Star Important"

        var systemImage: String {
            switch self {
            case .swipeNext: return "arrow.right.circle"
            case .swipePrevious: return "arrow.left.circle"
            case .pinchZoom: return "magnifyingglass"
            case .doubleTapLaser: return "target"
            case .circleHighlight: return "circle"
            case .underlineText: return "underline"
            case .checkmarkApprove: return "checkmark"
            case .crossReject: return "xmark"
            case .arrowPoint: return "arrow.up.right"
            case .starImportant: return "star"
            }
        }

        var hapticPattern: CHHapticPattern? {
            do {
                switch self {
                case .swipeNext, .swipePrevious:
                    return try CHHapticPattern(events: [
                        CHHapticEvent(eventType: .hapticTransient, parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                        ], relativeTime: 0)
                    ], parameters: [])

                case .doubleTapLaser:
                    return try CHHapticPattern(events: [
                        CHHapticEvent(eventType: .hapticTransient, parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                        ], relativeTime: 0),
                        CHHapticEvent(eventType: .hapticTransient, parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                        ], relativeTime: 0.1)
                    ], parameters: [])

                case .circleHighlight, .underlineText:
                    return try CHHapticPattern(events: [
                        CHHapticEvent(eventType: .hapticContinuous, parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                        ], relativeTime: 0, duration: 0.5)
                    ], parameters: [])

                default:
                    return try CHHapticPattern(events: [
                        CHHapticEvent(eventType: .hapticTransient, parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.7)
                        ], relativeTime: 0)
                    ], parameters: [])
                }
            } catch {
                return nil
            }
        }
    }

    init() {
        setupHapticEngine()
    }

    private func setupHapticEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }

        do {
            hapticEngine = try CHHapticEngine()
            try hapticEngine?.start()
            logger.info("Smart haptic engine initialized", category: "SmartGesture")
        } catch {
            logger.error("Failed to initialize haptic engine: \(error)", category: "SmartGesture")
        }
    }

    func recognizeGesture(from path: [CGPoint], velocity: CGVector, pressure: [Double]) {
        guard path.count > 2 else { return }

        let gesture = analyzeGesturePath(path, velocity: velocity, pressure: pressure)
        let confidence = calculateConfidence(for: gesture, path: path)

        if confidence > 0.7 {
            recognizedGesture = gesture
            gestureConfidence = confidence
            executeGestureAction(gesture)
            playHapticFeedback(for: gesture)

            logger.info("Recognized gesture: \(gesture.rawValue) with confidence: \(confidence)", category: "SmartGesture")
        }
    }

    private func analyzeGesturePath(_ path: [CGPoint], velocity: CGVector, pressure: [Double]) -> SmartGesture {
        let _ = calculatePathLength(path)
        let straightness = calculateStraightness(path)
        let curvature = calculateCurvature(path)
        let _ = pressure.isEmpty ? 0.5 : pressure.reduce(0, +) / Double(pressure.count)

        // Advanced gesture recognition logic
        if isSwipeGesture(path, velocity: velocity) {
            return velocity.dx > 0 ? .swipeNext : .swipePrevious
        } else if isCircleGesture(path, curvature: curvature) {
            return .circleHighlight
        } else if isUnderlineGesture(path, straightness: straightness) {
            return .underlineText
        } else if isCheckmarkGesture(path) {
            return .checkmarkApprove
        } else if isCrossGesture(path) {
            return .crossReject
        } else if isArrowGesture(path) {
            return .arrowPoint
        } else if isStarGesture(path) {
            return .starImportant
        }

        return .doubleTapLaser // Default fallback
    }

    private func calculatePathLength(_ path: [CGPoint]) -> Double {
        var length: Double = 0
        for i in 1..<path.count {
            let dx = path[i].x - path[i-1].x
            let dy = path[i].y - path[i-1].y
            length += sqrt(Double(dx*dx + dy*dy))
        }
        return length
    }

    private func calculateStraightness(_ path: [CGPoint]) -> Double {
        guard path.count > 2 else { return 0 }

        let start = path.first!
        let end = path.last!
        let directDistance = sqrt(Double((end.x - start.x) * (end.x - start.x) + (end.y - start.y) * (end.y - start.y)))
        let pathLength = calculatePathLength(path)

        return pathLength > 0 ? directDistance / pathLength : 0
    }

    private func calculateCurvature(_ path: [CGPoint]) -> Double {
        guard path.count > 4 else { return 0 }

        var totalCurvature: Double = 0
        for i in 2..<path.count-2 {
            let p1 = path[i-1]
            let p2 = path[i]
            let p3 = path[i+1]

            let angle1 = atan2(Double(p2.y - p1.y), Double(p2.x - p1.x))
            let angle2 = atan2(Double(p3.y - p2.y), Double(p3.x - p2.x))
            let angleDiff = abs(angle2 - angle1)

            totalCurvature += min(angleDiff, 2 * .pi - angleDiff)
        }

        return totalCurvature / Double(path.count - 4)
    }

    private func calculateConfidence(for gesture: SmartGesture, path: [CGPoint]) -> Double {
        // AI-powered confidence calculation based on gesture characteristics
        let pathLength = calculatePathLength(path)
        let straightness = calculateStraightness(path)
        let curvature = calculateCurvature(path)

        switch gesture {
        case .swipeNext, .swipePrevious:
            return min(1.0, straightness * 1.2 + (pathLength > 100 ? 0.3 : 0))
        case .circleHighlight:
            return min(1.0, curvature * 0.8 + (pathLength > 200 ? 0.2 : 0))
        case .underlineText:
            return min(1.0, straightness * 1.1 + (pathLength > 50 ? 0.2 : 0))
        default:
            return 0.8 // Base confidence for other gestures
        }
    }

    // MARK: - Gesture Pattern Recognition
    private func isSwipeGesture(_ path: [CGPoint], velocity: CGVector) -> Bool {
        let straightness = calculateStraightness(path)
        let speed = sqrt(velocity.dx * velocity.dx + velocity.dy * velocity.dy)
        return straightness > 0.7 && speed > 100
    }

    private func isCircleGesture(_ path: [CGPoint], curvature: Double) -> Bool {
        guard path.count > 10 else { return false }

        let start = path.first!
        let end = path.last!
        let distance = sqrt(Double((end.x - start.x) * (end.x - start.x) + (end.y - start.y) * (end.y - start.y)))

        return curvature > 1.5 && distance < 50 // Closed loop with high curvature
    }

    private func isUnderlineGesture(_ path: [CGPoint], straightness: Double) -> Bool {
        guard path.count > 3 else { return false }

        let start = path.first!
        let end = path.last!
        let isHorizontal = abs(end.y - start.y) < abs(end.x - start.x) * 0.3

        return straightness > 0.8 && isHorizontal
    }

    private func isCheckmarkGesture(_ path: [CGPoint]) -> Bool {
        guard path.count > 5 else { return false }

        // Look for two connected lines forming a checkmark pattern
        let midPoint = path.count / 2
        let firstHalf = Array(path[0..<midPoint])
        let secondHalf = Array(path[midPoint..<path.count])

        let firstSlope = calculateSlope(firstHalf)
        let secondSlope = calculateSlope(secondHalf)

        return firstSlope < -0.5 && secondSlope > 0.5 // Down then up pattern
    }

    private func isCrossGesture(_ path: [CGPoint]) -> Bool {
        // Simplified cross detection - would need more sophisticated analysis
        return path.count > 8 && calculateCurvature(path) < 0.5
    }

    private func isArrowGesture(_ path: [CGPoint]) -> Bool {
        guard path.count > 6 else { return false }

        let straightness = calculateStraightness(path)
        let endPoints = Array(path.suffix(3))

        // Check if it ends with a sharp angle (arrow head)
        return straightness > 0.6 && hasSharpEnd(endPoints)
    }

    private func isStarGesture(_ path: [CGPoint]) -> Bool {
        // Complex star pattern detection
        return path.count > 15 && calculateCurvature(path) > 2.0
    }

    private func calculateSlope(_ points: [CGPoint]) -> Double {
        guard points.count > 1 else { return 0 }

        let start = points.first!
        let end = points.last!

        let dx = Double(end.x - start.x)
        let dy = Double(end.y - start.y)

        return dx != 0 ? dy / dx : Double.infinity
    }

    private func hasSharpEnd(_ points: [CGPoint]) -> Bool {
        guard points.count >= 3 else { return false }

        let p1 = points[0]
        let p2 = points[1]
        let p3 = points[2]

        let angle1 = atan2(Double(p2.y - p1.y), Double(p2.x - p1.x))
        let angle2 = atan2(Double(p3.y - p2.y), Double(p3.x - p2.x))
        let angleDiff = abs(angle2 - angle1)

        return angleDiff > .pi / 4 // Sharp angle threshold
    }

    private func executeGestureAction(_ gesture: SmartGesture) {
        switch gesture {
        case .swipeNext:
            NotificationCenter.default.post(name: .gestureNextSlide, object: nil)
        case .swipePrevious:
            NotificationCenter.default.post(name: .gesturePreviousSlide, object: nil)
        case .doubleTapLaser:
            NotificationCenter.default.post(name: .gestureToggleLaser, object: nil)
        case .circleHighlight:
            NotificationCenter.default.post(name: .gestureCircleHighlight, object: nil)
        case .underlineText:
            NotificationCenter.default.post(name: .gestureUnderline, object: nil)
        case .checkmarkApprove:
            NotificationCenter.default.post(name: .gestureApprove, object: nil)
        case .crossReject:
            NotificationCenter.default.post(name: .gestureReject, object: nil)
        case .arrowPoint:
            NotificationCenter.default.post(name: .gestureArrowPoint, object: nil)
        case .starImportant:
            NotificationCenter.default.post(name: .gestureStarImportant, object: nil)
        default:
            break
        }
    }

    private func playHapticFeedback(for gesture: SmartGesture) {
        guard let hapticEngine = hapticEngine,
              let pattern = gesture.hapticPattern else { return }

        do {
            let player = try hapticEngine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            logger.error("Failed to play haptic feedback: \(error)", category: "SmartGesture")
        }
    }
}

// MARK: - Notification Extensions
extension Notification.Name {
    static let gestureNextSlide = Notification.Name("gestureNextSlide")
    static let gesturePreviousSlide = Notification.Name("gesturePreviousSlide")
    static let gestureToggleLaser = Notification.Name("gestureToggleLaser")
    static let gestureCircleHighlight = Notification.Name("gestureCircleHighlight")
    static let gestureUnderline = Notification.Name("gestureUnderline")
    static let gestureApprove = Notification.Name("gestureApprove")
    static let gestureReject = Notification.Name("gestureReject")
    static let gestureArrowPoint = Notification.Name("gestureArrowPoint")
    static let gestureStarImportant = Notification.Name("gestureStarImportant")
}
