import SwiftUI
import Foundation

@available(iOS 17.0, *)
@main
struct Ipad_PresenterApp: App {
    @StateObject private var presentationState: PresentationState
    @StateObject private var externalDisplayManager: ExternalDisplayManager
    @StateObject private var userPreferences = UserPreferences.shared

    init() {
        // Create a single instance of PresentationState
        let state = PresentationState()

        // Initialize the StateObjects with the single instance
        _presentationState = StateObject(wrappedValue: state)
        _externalDisplayManager = StateObject(wrappedValue: ExternalDisplayManager(presentationState: state))
    }

    var body: some Scene {
        WindowGroup {
            ModernContentView()
                .environmentObject(presentationState)
                .environmentObject(externalDisplayManager)
                .environmentObject(userPreferences)
        }
        .windowResizability(.contentSize)
    }
}
