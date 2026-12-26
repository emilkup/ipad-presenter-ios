import SwiftUI
import Combine
import Foundation

#if canImport(UIKit)
import UIKit
#endif

/// Manages external display connections and presentation for iOS 17+
/// Uses modern UIScene-based APIs for robust external display management
///
/// The class is marked with @MainActor to ensure all UI operations run on the main thread.
/// Notification handlers are configured with Task { @MainActor in ... } to ensure proper actor isolation
/// in Swift 6 and avoid capturing non-Sendable types in @Sendable contexts.
@MainActor
class ExternalDisplayManager: ObservableObject {
    @Published var isExternalDisplayConnected = false
    @Published var isPaused: Bool = false
    @Published var isShowingWindow: Bool = false

    private var presentationState: PresentationState
    private var cancellables = Set<AnyCancellable>()

    #if canImport(UIKit)
    private var externalScreenWindow: UIWindow?
    private var sceneConnectionObserver: Any?
    private var sceneDisconnectionObserver: Any?
    #endif

    init(presentationState: PresentationState) {
        self.presentationState = presentationState
        setupObservers()
        setupExternalDisplayDetection()
    }

    private func setupObservers() {
        // Observe changes in presentation state to update content
        presentationState.$activePresentation
            .combineLatest(presentationState.$currentSlideIndex)
            .debounce(for: .milliseconds(100), scheduler: RunLoop.main)
            .sink { [weak self] _, _ in
                Task { @MainActor in
                    self?.handlePresentationUpdate()
                }
            }
            .store(in: &cancellables)
    }

    private func setupExternalDisplayDetection() {
        #if canImport(UIKit)
        // Since we're targeting iOS 17.0+, always use the modern approach
        setupExternalDisplayNotifications()

        // Check for existing external displays
        checkForExistingExternalDisplay()
        #endif
    }

    #if canImport(UIKit)
    private func setupExternalDisplayNotifications() {
        // Use UIScene-based notifications for iOS 17+
        sceneConnectionObserver = NotificationCenter.default.addObserver(
            forName: UIScene.willConnectNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self else { return }

            // Extract scene object outside of the @MainActor task to avoid capturing non-Sendable notification
            let scene = notification.object as? UIWindowScene

            // Wrap in Task with @MainActor to ensure proper actor isolation in Swift 6
            Task { @MainActor in
                if let scene = scene,
                   scene.screen != UIScreen.main && scene.activationState != .unattached {
                    print("Attempting to setup external display for scene")
                    self.setupExternalDisplayForScene(scene)
                }
            }
        }

        sceneDisconnectionObserver = NotificationCenter.default.addObserver(
            forName: UIScene.didDisconnectNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self else { return }

            // Extract scene object outside of the @MainActor task to avoid capturing non-Sendable notification
            let scene = notification.object as? UIWindowScene

            // Wrap in Task with @MainActor to ensure proper actor isolation in Swift 6
            Task { @MainActor in
                if let scene = scene,
                   scene.screen != UIScreen.main {
                    print("Tearing down external display for disconnected scene")
                    self.tearDownExternalDisplay()
                }
            }
        }
    }

    private func checkForExistingExternalDisplay() {
        // Use modern scene management for iOS 17+
        let externalScenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { windowScene in
                // More robust check for external displays
                windowScene.screen != UIScreen.main &&
                windowScene.activationState != .unattached
            }

        if let firstExternalScene = externalScenes.first {
            setupExternalDisplayForScene(firstExternalScene)
        }
    }

    private func setupExternalDisplayForScene(_ scene: UIWindowScene) {
        guard externalScreenWindow == nil else { return }

        // Ensure scene is active and suitable for external display
        guard scene.activationState != .unattached else {
            print("Scene is not active, skipping external display setup")
            return
        }

        let window = UIWindow(windowScene: scene)

        // Configure window for true fullscreen across all resolutions
        window.frame = scene.screen.bounds
        window.backgroundColor = UIColor.black

        let hostingController = UIHostingController(
            rootView: ExternalDisplayView()
                .environmentObject(presentationState)
                .environmentObject(self) // Pass self to the view
                .ignoresSafeArea(.all) // Ensure fullscreen coverage
        )

        // Configure hosting controller for aggressive fullscreen
        hostingController.view.backgroundColor = UIColor.black
        hostingController.view.frame = scene.screen.bounds
        hostingController.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        // Disable all safe area adjustments for true fullscreen (especially for cable connections)
        if #available(iOS 16.4, *) {
            hostingController.safeAreaRegions = []
        }

        // Additional safe area overrides for cable connections
        hostingController.additionalSafeAreaInsets = UIEdgeInsets.zero
        hostingController.view.insetsLayoutMarginsFromSafeArea = false

        window.rootViewController = hostingController

        // Safer constraint setup - avoid conflicting translatesAutoresizingMaskIntoConstraints
        if let rootView = window.rootViewController?.view {
            // Keep autoresizing masks for simpler layout
            rootView.translatesAutoresizingMaskIntoConstraints = true
            rootView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            rootView.frame = window.bounds
        }

        window.isHidden = false
        window.makeKeyAndVisible()

        externalScreenWindow = window
        isExternalDisplayConnected = true

        print("External display connected via scene: \(scene.screen.bounds)")
        print("External display resolution: \(scene.screen.bounds.width) x \(scene.screen.bounds.height)")
        print("External display scale: \(scene.screen.scale)")
        print("Scene activation state: \(scene.activationState.rawValue)")
    }

    /// Public method to explicitly stop mirroring and tear down the external display.
    /// Triggers the external display to show the idle screen (e.g., "Start Presentation").
    public func togglePause() {
        isPaused.toggle()
        print("External display isPaused state toggled to: \(isPaused)")
    }

    public func showIdleScreen() {
        print("Switching external display to idle screen.")
        isPaused = true
        presentationState.clearActivePresentation()
    }

    /// Public method to explicitly stop mirroring and tear down the external display.
    public func stopMirroring() {
        // This method is already on the MainActor, so no need for a Task.
        print("Explicitly stopping mirroring via public method.")
        tearDownExternalDisplay()
    }

    private func tearDownExternalDisplay() {
        externalScreenWindow?.isHidden = true
        externalScreenWindow = nil
        isExternalDisplayConnected = false
        print("External display disconnected")
    }

    private nonisolated func tearDownExternalDisplayForDeinit() {
        // Safe cleanup that can be called from deinit
        // This avoids using Task and potential retain cycles
        // UIKit operations should be safe to call from deinit when not retained elsewhere
        DispatchQueue.main.async { [weak self] in
            self?.externalScreenWindow?.isHidden = true
            self?.externalScreenWindow = nil
        }
    }
    #endif

    private func handlePresentationUpdate() {
        // This will trigger updates to the external display view
        print("Presentation state updated - external display should refresh")
    }

    func toggleWindow() {
        #if canImport(UIKit)
        if isShowingWindow {
            // Spiegelung AUS
            stopMirroring()
        } else {
            // Spiegelung AN
            if let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.screen != UIScreen.main && $0.activationState != .unattached }) {
                setupExternalDisplayForScene(scene)
            }
        }
        #endif
        isShowingWindow.toggle()
    }

    deinit {
        cancellables.removeAll()
        #if canImport(UIKit)
        // Remove observers
        if let observer = sceneConnectionObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        if let observer = sceneDisconnectionObserver {
            NotificationCenter.default.removeObserver(observer)
        }

        // Safe cleanup without using Task in deinit
        tearDownExternalDisplayForDeinit()
        #endif
    }
}
