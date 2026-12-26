import SwiftUI

struct LoadingView: View {
    let message: String
    let showProgress: Bool
    let progress: Double

    init(message: String = "Loading...", showProgress: Bool = false, progress: Double = 0.0) {
        self.message = message
        self.showProgress = showProgress
        self.progress = progress
    }

    var body: some View {
        VStack(spacing: 20) {
            if showProgress {
                ProgressView(value: progress, total: 1.0)
                    .progressViewStyle(CircularProgressViewStyle(tint: .accentColor))
                    .scaleEffect(1.5)
            } else {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .accentColor))
                    .scaleEffect(1.5)
            }

            Text(message)
                .font(.headline)
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)

            if showProgress {
                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(30)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 10)
    }
}

struct LoadingOverlay: ViewModifier {
    let isLoading: Bool
    let message: String
    let showProgress: Bool
    let progress: Double

    func body(content: Content) -> some View {
        ZStack {
            content
                .disabled(isLoading)
                .blur(radius: isLoading ? 2 : 0)

            if isLoading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()

                LoadingView(
                    message: message,
                    showProgress: showProgress,
                    progress: progress
                )
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isLoading)
    }
}

extension View {
    func loadingOverlay(
        isLoading: Bool,
        message: String = "Loading...",
        showProgress: Bool = false,
        progress: Double = 0.0
    ) -> some View {
        modifier(LoadingOverlay(
            isLoading: isLoading,
            message: message,
            showProgress: showProgress,
            progress: progress
        ))
    }
}

#Preview {
    VStack {
        LoadingView()
        LoadingView(message: "Importing presentations...", showProgress: true, progress: 0.65)
    }
    .padding()
}
