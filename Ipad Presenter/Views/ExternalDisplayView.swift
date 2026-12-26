import SwiftUI
import Combine

struct ExternalDisplayView: View {
    @EnvironmentObject private var presentationState: PresentationState
    @EnvironmentObject var externalDisplayManager: ExternalDisplayManager

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Always fill the entire external display with true fullscreen
                Color.black
                    .ignoresSafeArea(.all)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if presentationState.isPresenting, let slide = presentationState.currentSlide, !externalDisplayManager.isPaused {
                    EnhancedSlideView(
                        htmlContent: slide.content,
                        isPreview: false,
                        isExternalDisplay: true,
                        availableSize: geometry.size
                    )
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                    .ignoresSafeArea(.all)
                    .onAppear {
                        print("Showing slide \(presentationState.currentSlideIndex + 1) on external display")
                        print("External display size: \(geometry.size)")
                        print("External display frame: width=\(geometry.size.width), height=\(geometry.size.height)")
                        print("16:9 aspect ratio enforced for external display")
                    }
                } else {
                    // Responsive placeholder for all screen sizes and resolutions
                    VStack(spacing: max(24, min(geometry.size.width, geometry.size.height) * 0.03)) {
                        Image(systemName: "tv")
                            .font(.system(size: min(geometry.size.width, geometry.size.height) * 0.08, weight: .ultraLight))
                            .foregroundColor(.white.opacity(0.6))

                        VStack(spacing: max(12, min(geometry.size.width, geometry.size.height) * 0.015)) {
                            Text("Externe Anzeige bereit")
                                .font(.system(size: min(geometry.size.width, geometry.size.height) * 0.05, weight: .bold))
                                .foregroundColor(.white)
                                .minimumScaleFactor(0.5)
                                .lineLimit(1)

                            Text("Starte eine Präsentation auf dem iPad")
                                .font(.system(size: min(geometry.size.width, geometry.size.height) * 0.025, weight: .medium))
                                .foregroundColor(.gray)
                                .minimumScaleFactor(0.5)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                        }

                        HStack(spacing: max(16, geometry.size.width * 0.02)) {
                            Image(systemName: "ipad")
                                .foregroundColor(.blue)
                            Text("→")
                                .foregroundColor(.gray)
                            Image(systemName: "tv")
                                .foregroundColor(.green)
                        }
                        .font(.system(size: min(geometry.size.width, geometry.size.height) * 0.04))
                        .padding(.top, max(20, geometry.size.height * 0.02))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea(.all)
        .background(Color.black)
        .onAppear {
            print("External display view appeared")
        }
        .onChange(of: presentationState.currentSlideIndex) { _, newValue in
            print("External display: slide changed to \(newValue)")
        }
    }
}
