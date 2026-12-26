import SwiftUI

// MARK: - Enhanced View Extensions
extension View {
    /// Adds a modern glass morphism effect
    @ViewBuilder
    func glassMorphism() -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(.white.opacity(0.2), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
            )
    }

    /// Adds a modern card style with hover effects
    @ViewBuilder
    func modernCard(isPressed: Bool = false) -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.regularMaterial)
                    .shadow(
                        color: .black.opacity(isPressed ? 0.2 : 0.1),
                        radius: isPressed ? 8 : 12,
                        x: 0,
                        y: isPressed ? 4 : 6
                    )
            )
            .scaleEffect(isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isPressed)
    }

    /// Adds a floating action button style
    @ViewBuilder
    func floatingButton(color: Color = .blue) -> some View {
        self
            .foregroundColor(.white)
            .background(
                Circle()
                    .fill(color)
                    .shadow(color: color.opacity(0.4), radius: 8, x: 0, y: 4)
            )
    }

    /// Adds press animation effects
    @ViewBuilder
    func pressAnimation() -> some View {
        self
            .scaleEffect(1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: UUID())
    }

    /// Custom press events for better control
    func pressEvents(
        onPress: @escaping () -> Void,
        onRelease: @escaping () -> Void
    ) -> some View {
        self
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in onPress() }
                    .onEnded { _ in onRelease() }
            )
    }

    /// Adds a shimmer loading effect
    @ViewBuilder
    func shimmer(isActive: Bool = true) -> some View {
        self
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: [
                                .clear,
                                .white.opacity(0.4),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .rotationEffect(.degrees(30))
                    .offset(x: isActive ? 200 : -200)
                    .animation(
                        .linear(duration: 1.5).repeatForever(autoreverses: false),
                        value: isActive
                    )
                    .clipped()
            )
            .clipped()
    }

    /// Adds a modern border with gradient
    @ViewBuilder
    func modernBorder(color: Color = .blue, width: CGFloat = 2) -> some View {
        self
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        LinearGradient(
                            colors: [color, color.opacity(0.5)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: width
                    )
            )
    }

    /// Adds a pulsing animation
    @ViewBuilder
    func pulse(isActive: Bool = true) -> some View {
        self
            .scaleEffect(isActive ? 1.05 : 1.0)
            .animation(
                .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                value: isActive
            )
    }
}

// MARK: - Modern Button Styles
struct ModernButtonStyle: ButtonStyle {
    let color: Color
    let isProminent: Bool

    init(color: Color = .blue, isProminent: Bool = false) {
        self.color = color
        self.isProminent = isProminent
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontWeight(.semibold)
            .foregroundColor(isProminent ? .white : color)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isProminent ? color : color.opacity(0.1))
                    .shadow(
                        color: isProminent ? color.opacity(0.3) : .clear,
                        radius: configuration.isPressed ? 4 : 8,
                        x: 0,
                        y: configuration.isPressed ? 2 : 4
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct FloatingButtonStyle: ButtonStyle {
    let color: Color
    let size: CGFloat

    init(color: Color = .blue, size: CGFloat = 56) {
        self.color = color
        self.size = size
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title2)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(color)
                    .shadow(
                        color: color.opacity(0.4),
                        radius: configuration.isPressed ? 4 : 12,
                        x: 0,
                        y: configuration.isPressed ? 2 : 6
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Custom Shapes
struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

struct WaveShape: Shape {
    var amplitude: CGFloat = 20
    var frequency: CGFloat = 2
    var phase: CGFloat = 0

    var animatableData: CGFloat {
        get { phase }
        set { phase = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        let midHeight = height / 2

        path.move(to: CGPoint(x: 0, y: midHeight))

        for x in stride(from: 0, through: width, by: 1) {
            let relativeX = x / width
            let sine = sin((relativeX * frequency * 2 * .pi) + phase)
            let y = midHeight + (sine * amplitude)
            path.addLine(to: CGPoint(x: x, y: y))
        }

        return path
    }
}

// MARK: - Haptic Feedback Helper
struct HapticFeedback {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
    }

    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}

struct ProgressRing: View {
    let progress: Double
    let lineWidth: CGFloat
    let color: Color

    init(progress: Double, lineWidth: CGFloat = 8, color: Color = .blue) {
        self.progress = progress
        self.lineWidth = lineWidth
        self.color = color
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.3), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    color,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.5), value: progress)
        }
    }
}

// MARK: - Error States
struct ErrorView: View {
    let title: String
    let message: String
    let retryAction: (() -> Void)?

    init(title: String, message: String, retryAction: (() -> Void)? = nil) {
        self.title = title
        self.message = message
        self.retryAction = retryAction
    }

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(.orange)

            VStack(spacing: 8) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.semibold)

                Text(message)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            if let retryAction = retryAction {
                Button(action: retryAction) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.clockwise")
                        Text("Try Again")
                    }
                }
                .buttonStyle(ModernButtonStyle(color: .blue, isProminent: true))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    VStack(spacing: 30) {
        Button("Modern Button") {}
            .buttonStyle(ModernButtonStyle(color: .blue, isProminent: true))

        Button("Floating Button") {}
            .buttonStyle(FloatingButtonStyle(color: .green))

        ProgressRing(progress: 0.7)
            .frame(width: 60, height: 60)

        ErrorView(
            title: "Something went wrong",
            message: "Unable to load the presentation. Please check your connection and try again.",
            retryAction: {}
        )

        // New presenter controls preview
        HStack(spacing: 16) {
            Button(action: {}) {
                Image(systemName: "backward.fill")
                    .font(.title2)
            }
            .buttonStyle(FloatingButtonStyle(color: .blue, size: 50))

            Button(action: {}) {
                Image(systemName: "play.fill")
                    .font(.title2)
            }
            .buttonStyle(FloatingButtonStyle(color: .green, size: 60))

            Button(action: {}) {
                Image(systemName: "forward.fill")
                    .font(.title2)
            }
            .buttonStyle(FloatingButtonStyle(color: .blue, size: 50))
        }

        // Enhanced slider
        VStack {
            Text("Laser Pointer Size")
            CustomSlider(value: .constant(0.5), color: .red)
        }
    }
    .padding()
}

// MARK: - Presenter UI Components
struct CustomSlider: View {
    @Binding var value: Double
    let color: Color

    init(value: Binding<Double>, color: Color = .blue) {
        self._value = value
        self.color = color
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Track
                RoundedRectangle(cornerRadius: 4)
                    .fill(color.opacity(0.2))
                    .frame(height: 8)

                // Progress
                RoundedRectangle(cornerRadius: 4)
                    .fill(color)
                    .frame(width: geometry.size.width * value, height: 8)

                // Thumb
                Circle()
                    .fill(color)
                    .frame(width: 20, height: 20)
                    .shadow(color: color.opacity(0.3), radius: 4, x: 0, y: 2)
                    .offset(x: geometry.size.width * value - 10)
                    .gesture(
                        DragGesture()
                            .onChanged { gesture in
                                let newValue = gesture.location.x / geometry.size.width
                                value = max(0, min(1, newValue))
                            }
                    )
            }
        }
        .frame(height: 20)
    }
}

struct PresenterControlPanel: View {
    @Binding var isPlaying: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onPlay: () -> Void

    var body: some View {
        HStack(spacing: 20) {
            Button(action: onPrevious) {
                Image(systemName: "backward.fill")
                    .font(.title2)
                    .foregroundColor(.white)
            }
            .buttonStyle(FloatingButtonStyle(color: .blue, size: 50))

            Button(action: onPlay) {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.title2)
                    .foregroundColor(.white)
            }
            .buttonStyle(FloatingButtonStyle(color: isPlaying ? .orange : .green, size: 60))

            Button(action: onNext) {
                Image(systemName: "forward.fill")
                    .font(.title2)
                    .foregroundColor(.white)
            }
            .buttonStyle(FloatingButtonStyle(color: .blue, size: 50))
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

struct LaserPointerIndicator: View {
    let size: CGFloat
    let color: Color
    @State private var isPulsing = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .overlay(
                Circle()
                    .stroke(color.opacity(0.5), lineWidth: 2)
                    .scaleEffect(isPulsing ? 1.5 : 1.0)
                    .opacity(isPulsing ? 0 : 1)
            )
            .onAppear {
                withAnimation(.easeOut(duration: 1.0).repeatForever(autoreverses: false)) {
                    isPulsing = true
                }
            }
    }
}

struct SlideProgressIndicator: View {
    let currentSlide: Int
    let totalSlides: Int
    let color: Color

    var progress: Double {
        guard totalSlides > 0 else { return 0 }
        return Double(currentSlide) / Double(totalSlides)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Slide \(currentSlide) of \(totalSlides)")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(color)
            }

            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: color))
                .scaleEffect(y: 1.5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}
