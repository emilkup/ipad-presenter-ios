import SwiftUI

struct NavigationButton: View {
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

extension View {
    /// Compatibility helper for iOS versions
    @ViewBuilder
    func hideScrollContentBackground() -> some View {
        self.background(Color.clear)
    }

    @ViewBuilder
    func modernCardStyle() -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.regularMaterial)
                    .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 8)
            )
    }

    @ViewBuilder
    func glassCardStyle() -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .stroke(.white.opacity(0.2), lineWidth: 1)
                    .shadow(color: .black.opacity(0.15), radius: 15, x: 0, y: 5)
            )
    }
}

// MARK: - CGRect Extensions
extension CGRect {
    func normalize(to containerSize: CGSize) -> CGRect {
        return CGRect(
            x: self.minX / containerSize.width,
            y: self.minY / containerSize.height,
            width: self.width / containerSize.width,
            height: self.height / containerSize.height
        )
    }

    func denormalize(to containerSize: CGSize) -> CGRect {
        return CGRect(
            x: self.minX * containerSize.width,
            y: self.minY * containerSize.height,
            width: self.width * containerSize.width,
            height: self.height * containerSize.height
        )
    }
}
