import Foundation
import SwiftUI

// MARK: - Notification Names
extension Notification.Name {
    static let savePresentation = Notification.Name("savePresentation")
    static let notesUpdated = Notification.Name("notesUpdated")
}

@MainActor
class PresentationState: ObservableObject {
    @Published var activePresentation: Presentation?
    @Published var currentSlideIndex: Int = 0
    @Published var elapsedTime: TimeInterval = 0
    @Published var isAutoAdvanceEnabled: Bool = false
    @Published var autoAdvanceInterval: TimeInterval = 30.0
    @Published private(set) var slideHistory: [Int] = []
    @Published private(set) var currentSlideElapsedTime: TimeInterval = 0
    @Published var slideZoomScale: Double = 1.0
    @Published var slideScrollOffset: CGPoint = .zero

    private var autoAdvanceTimer: Timer?
    private var slideTimer: Timer?
    private var presentationTimer: Timer?
    private var notesAutoSaveTimer: Timer?

    private let notesAutoSaveDelay: TimeInterval = 1.5 // Save 1.5 seconds after typing stops

    var isPresenting: Bool {
        activePresentation != nil
    }

    var currentSlide: Slide? {
        guard let presentation = activePresentation, presentation.slides.indices.contains(currentSlideIndex) else { return nil }
        return presentation.slides[currentSlideIndex]
    }

    var nextSlide: Slide? {
        guard let presentation = activePresentation, currentSlideIndex < presentation.slides.count - 1 else { return nil }
        return presentation.slides[currentSlideIndex + 1]
    }

    func start(presentation: Presentation) {
        self.activePresentation = presentation
        self.currentSlideIndex = 0
        self.slideHistory = [0]
        self.currentSlideElapsedTime = 0
        self.elapsedTime = 0
        startSlideTimer()
        startPresentationTimer()
        if isAutoAdvanceEnabled {
            startAutoAdvanceTimer()
        }
    }

    func stop() {
        stopAllTimers()
        self.activePresentation = nil
        self.slideHistory = []
        self.currentSlideElapsedTime = 0
        self.elapsedTime = 0
    }

    func clearActivePresentation() {
        activePresentation = nil
    }

    func goToNextSlide() {
        guard let presentation = activePresentation, currentSlideIndex < presentation.slides.count - 1 else { return }
        addToHistory(currentSlideIndex)
        currentSlideIndex += 1
        resetSlideTimer()
        if isAutoAdvanceEnabled {
            restartAutoAdvanceTimer()
        }
    }

    func goToPreviousSlide() {
        guard currentSlideIndex > 0 else { return }
        addToHistory(currentSlideIndex)
        currentSlideIndex -= 1
        resetSlideTimer()
        if isAutoAdvanceEnabled {
            restartAutoAdvanceTimer()
        }
    }

    func goToFirst() {
        addToHistory(currentSlideIndex)
        currentSlideIndex = 0
        resetSlideTimer()
        if isAutoAdvanceEnabled {
            restartAutoAdvanceTimer()
        }
    }

    func goToLast() {
        guard let presentation = activePresentation else { return }
        addToHistory(currentSlideIndex)
        currentSlideIndex = presentation.slides.count - 1
        resetSlideTimer()
        if isAutoAdvanceEnabled {
            restartAutoAdvanceTimer()
        }
    }

    func goToSlide(_ index: Int) {
        guard let presentation = activePresentation,
              index >= 0,
              index < presentation.slides.count else { return }

        addToHistory(currentSlideIndex)
        currentSlideIndex = index
        resetSlideTimer()
        if isAutoAdvanceEnabled {
            restartAutoAdvanceTimer()
        }
    }

    func skipForward(by count: Int = 5) {
        guard let presentation = activePresentation else { return }
        addToHistory(currentSlideIndex)
        currentSlideIndex = min(presentation.slides.count - 1, currentSlideIndex + count)
        resetSlideTimer()
        if isAutoAdvanceEnabled {
            restartAutoAdvanceTimer()
        }
    }

    func skipBackward(by count: Int = 5) {
        addToHistory(currentSlideIndex)
        currentSlideIndex = max(0, currentSlideIndex - count)
        resetSlideTimer()
        if isAutoAdvanceEnabled {
            restartAutoAdvanceTimer()
        }
    }

    func goBack() {
        guard !slideHistory.isEmpty else { return }
        let previousIndex = slideHistory.removeLast()
        currentSlideIndex = previousIndex
        resetSlideTimer()
        if isAutoAdvanceEnabled {
            restartAutoAdvanceTimer()
        }
    }

    func updateNotes(_ notes: String) {
        guard let presentation = activePresentation, presentation.slides.indices.contains(currentSlideIndex) else { return }
        activePresentation?.slides[currentSlideIndex].notes = notes

        // Schedule auto-save after notes update
        scheduleNotesAutoSave()
    }

    // MARK: - Enhanced Notes Functions

    private func scheduleNotesAutoSave() {
        notesAutoSaveTimer?.invalidate()
        notesAutoSaveTimer = Timer.scheduledTimer(withTimeInterval: notesAutoSaveDelay, repeats: false) { [weak self] _ in
            DispatchQueue.main.async { [weak self] in
                self?.saveActivePresentation()
            }
        }
    }

    func saveActivePresentation() {
        // This will be called from ContentView to save the presentation
        NotificationCenter.default.post(name: .savePresentation, object: nil)
    }

    func exportAllNotes() -> String {
        guard let presentation = activePresentation else { return "" }

        var exportText = "# Notizen für: \(presentation.fileName)\n\n"
        exportText += "Exportiert am: \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))\n\n"

        for (index, slide) in presentation.slides.enumerated() {
            exportText += "## Folie \(index + 1)\n"
            if !slide.notes.isEmpty {
                exportText += slide.notes + "\n\n"
            } else {
                exportText += "*Keine Notizen*\n\n"
            }
            exportText += "---\n\n"
        }

        return exportText
    }

    func clearAllNotes() {
        guard let presentation = activePresentation else { return }
        for index in presentation.slides.indices {
            activePresentation?.slides[index].notes = ""
        }
        saveActivePresentation()
    }

    func copyNotesToNextSlide() {
        guard let presentation = activePresentation,
              presentation.slides.indices.contains(currentSlideIndex),
              presentation.slides.indices.contains(currentSlideIndex + 1) else { return }

        let currentNotes = presentation.slides[currentSlideIndex].notes
        activePresentation?.slides[currentSlideIndex + 1].notes = currentNotes
        saveActivePresentation()
    }

    func hasNotesForCurrentSlide() -> Bool {
        guard let presentation = activePresentation,
              presentation.slides.indices.contains(currentSlideIndex) else { return false }
        return !presentation.slides[currentSlideIndex].notes.isEmpty
    }

    func updateCurrentSlideNotes(_ notes: String) {
        guard let _ = activePresentation,
              activePresentation?.slides.indices.contains(currentSlideIndex) == true else { return }

        activePresentation?.slides[currentSlideIndex].notes = notes
        saveActivePresentation()

        // Notify listeners that notes have changed
        objectWillChange.send()
    }

    func getTotalNotesCount() -> Int {
        guard let presentation = activePresentation else { return 0 }
        return presentation.slides.compactMap { $0.notes.isEmpty ? nil : $0.notes }.count
    }

    // MARK: - Auto-Advance Functions

    func toggleAutoAdvance() {
        isAutoAdvanceEnabled.toggle()
        if isAutoAdvanceEnabled && isPresenting {
            startAutoAdvanceTimer()
        } else {
            stopAutoAdvanceTimer()
        }
    }

    func setAutoAdvanceInterval(_ interval: TimeInterval) {
        autoAdvanceInterval = interval
        if isAutoAdvanceEnabled && isPresenting {
            restartAutoAdvanceTimer()
        }
    }

    // MARK: - Timer Management

    private func startSlideTimer() {
        stopSlideTimer()
        slideTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.currentSlideElapsedTime += 1
            }
        }
    }

    private func resetSlideTimer() {
        currentSlideElapsedTime = 0
        startSlideTimer()
    }

    private func stopSlideTimer() {
        slideTimer?.invalidate()
        slideTimer = nil
    }

    private func startPresentationTimer() {
        stopPresentationTimer()
        presentationTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.elapsedTime += 1
            }
        }
    }

    private func stopPresentationTimer() {
        presentationTimer?.invalidate()
        presentationTimer = nil
    }

    private func startAutoAdvanceTimer() {
        stopAutoAdvanceTimer()
        autoAdvanceTimer = Timer.scheduledTimer(withTimeInterval: autoAdvanceInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.autoAdvanceToNextSlide()
            }
        }
    }

    private func restartAutoAdvanceTimer() {
        guard isAutoAdvanceEnabled else { return }
        startAutoAdvanceTimer()
    }

    private func stopAutoAdvanceTimer() {
        autoAdvanceTimer?.invalidate()
        autoAdvanceTimer = nil
    }


    private func autoAdvanceToNextSlide() {
        guard isAutoAdvanceEnabled else { return }
        goToNextSlide()
    }

    private func addToHistory(_ slideIndex: Int) {
        slideHistory.append(slideIndex)
        // Keep history limited to 50 entries
        if slideHistory.count > 50 {
            slideHistory.removeFirst()
        }
    }

    // MARK: - Analytics & Statistics

    var currentSlideProgress: Double {
        guard let presentation = activePresentation else { return 0 }
        return Double(currentSlideIndex + 1) / Double(presentation.slides.count)
    }

    var remainingSlides: Int {
        guard let presentation = activePresentation else { return 0 }
        return max(0, presentation.slides.count - currentSlideIndex - 1)
    }

    var averageTimePerSlide: TimeInterval {
        guard elapsedTime > 0, currentSlideIndex > 0 else { return 0 }
        return elapsedTime / TimeInterval(currentSlideIndex + 1)
    }

    var estimatedTimeRemaining: TimeInterval {
        let avgTime = averageTimePerSlide
        guard avgTime > 0 else { return 0 }
        return avgTime * TimeInterval(remainingSlides)
    }

    func setActivePresentation(_ presentation: Presentation) {
        self.activePresentation = presentation
        self.currentSlideIndex = 0
        self.slideHistory = []
        self.currentSlideElapsedTime = 0
        self.elapsedTime = 0
    }

    // MARK: - Public Timer Control

    func stopAllTimers() {
        stopSlideTimer()
        stopAutoAdvanceTimer()
        stopPresentationTimer()
    }

    func startTimers() {
        guard isPresenting else { return }
        startSlideTimer()
        startPresentationTimer()
        if isAutoAdvanceEnabled {
            startAutoAdvanceTimer()
        }
    }

    // MARK: - Slide Order Management

    func moveSlide(from source: IndexSet, to destination: Int) {
        guard var presentation = activePresentation else { return }

        // Remember current slide ID to maintain position
        let currentSlideId = presentation.slides[currentSlideIndex].id

        // Move slides in the array
        presentation.slides.move(fromOffsets: source, toOffset: destination)

        // Update current slide index to follow the moved slide
        if let newIndex = presentation.slides.firstIndex(where: { $0.id == currentSlideId }) {
            currentSlideIndex = newIndex
        }

        // Update the active presentation
        self.activePresentation = presentation

        // Trigger save
        NotificationCenter.default.post(name: .savePresentation, object: nil)
    }

    deinit {
        autoAdvanceTimer?.invalidate()
        slideTimer?.invalidate()
        presentationTimer?.invalidate()
        notesAutoSaveTimer?.invalidate()
    }
}

// MARK: - User Preferences
@MainActor
class UserPreferences: ObservableObject {
    static let shared = UserPreferences()

    private let userDefaults = UserDefaults.standard

    // MARK: - Welcome & Onboarding
    @Published var hasSeenWelcomeHints: Bool {
        didSet { userDefaults.set(hasSeenWelcomeHints, forKey: "hasSeenWelcomeHints") }
    }

    @Published var hasSeenDrawingTutorial: Bool {
        didSet { userDefaults.set(hasSeenDrawingTutorial, forKey: "hasSeenDrawingTutorial") }
    }

    // MARK: - Feature Toggles
    @Published var showWelcomeHints: Bool {
        didSet { userDefaults.set(showWelcomeHints, forKey: "showWelcomeHints") }
    }

    @Published var enableLaserPointer: Bool {
        didSet { userDefaults.set(enableLaserPointer, forKey: "enableLaserPointer") }
    }

    @Published var enableDrawingMode: Bool {
        didSet { userDefaults.set(enableDrawingMode, forKey: "enableDrawingMode") }
    }

    @Published var enableNotesPanel: Bool {
        didSet { userDefaults.set(enableNotesPanel, forKey: "enableNotesPanel") }
    }

    // MARK: - Display Settings
    @Published var showNextSlidePreview: Bool {
        didSet { userDefaults.set(showNextSlidePreview, forKey: "showNextSlidePreview") }
    }

    @Published var showProgressIndicator: Bool {
        didSet { userDefaults.set(showProgressIndicator, forKey: "showProgressIndicator") }
    }

    @Published var showSlideNumbers: Bool {
        didSet { userDefaults.set(showSlideNumbers, forKey: "showSlideNumbers") }
    }

    @Published var showCurrentTime: Bool {
        didSet { userDefaults.set(showCurrentTime, forKey: "showCurrentTime") }
    }

    // MARK: - Advanced Settings
    @Published var autoHideControlsDelay: Double {
        didSet { userDefaults.set(autoHideControlsDelay, forKey: "autoHideControlsDelay") }
    }

    @Published var laserPointerSize: Double {
        didSet { userDefaults.set(laserPointerSize, forKey: "laserPointerSize") }
    }

    @Published var laserPointerColor: String {
        didSet { userDefaults.set(laserPointerColor, forKey: "laserPointerColor") }
    }

    @Published var enableHapticFeedback: Bool {
        didSet { userDefaults.set(enableHapticFeedback, forKey: "enableHapticFeedback") }
    }

    @Published var enableSoundEffects: Bool {
        didSet { userDefaults.set(enableSoundEffects, forKey: "enableSoundEffects") }
    }

    private init() {
        // Initialize with saved values or defaults
        hasSeenWelcomeHints = userDefaults.object(forKey: "hasSeenWelcomeHints") as? Bool ?? false
        hasSeenDrawingTutorial = userDefaults.object(forKey: "hasSeenDrawingTutorial") as? Bool ?? false
        showWelcomeHints = userDefaults.object(forKey: "showWelcomeHints") as? Bool ?? true
        enableLaserPointer = userDefaults.object(forKey: "enableLaserPointer") as? Bool ?? true
        enableDrawingMode = userDefaults.object(forKey: "enableDrawingMode") as? Bool ?? true
        enableNotesPanel = userDefaults.object(forKey: "enableNotesPanel") as? Bool ?? true
        showNextSlidePreview = userDefaults.object(forKey: "showNextSlidePreview") as? Bool ?? true
        showProgressIndicator = userDefaults.object(forKey: "showProgressIndicator") as? Bool ?? true
        showSlideNumbers = userDefaults.object(forKey: "showSlideNumbers") as? Bool ?? true
        showCurrentTime = userDefaults.object(forKey: "showCurrentTime") as? Bool ?? true

        autoHideControlsDelay = userDefaults.object(forKey: "autoHideControlsDelay") as? Double ?? 5.0
        laserPointerSize = userDefaults.object(forKey: "laserPointerSize") as? Double ?? 20.0
        laserPointerColor = userDefaults.string(forKey: "laserPointerColor") ?? "red"
        enableHapticFeedback = userDefaults.object(forKey: "enableHapticFeedback") as? Bool ?? true
        enableSoundEffects = userDefaults.object(forKey: "enableSoundEffects") as? Bool ?? true
    }

    // MARK: - Convenience Methods
    func resetToDefaults() {
        hasSeenWelcomeHints = false
        hasSeenDrawingTutorial = false
        showWelcomeHints = true
        enableLaserPointer = true
        enableDrawingMode = true
        enableNotesPanel = true
        showNextSlidePreview = true
        showProgressIndicator = true
        showSlideNumbers = true
        showCurrentTime = true
        autoHideControlsDelay = 5.0
        laserPointerSize = 20.0
        laserPointerColor = "red"
        enableHapticFeedback = true
        enableSoundEffects = true
    }

    func markWelcomeHintsSeen() {
        hasSeenWelcomeHints = true
    }

    func shouldShowWelcomeHints() -> Bool {
        return showWelcomeHints && !hasSeenWelcomeHints
    }
}
