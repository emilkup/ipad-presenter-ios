import Foundation

class PersistenceService {
    static let shared = PersistenceService()
    private init() {}

    // MARK: - Instance methods for compatibility
    func loadPresentations() -> [Presentation] {
        return PersistenceService.loadPresentations()
    }

    func savePresentations(_ presentations: [Presentation]) {
        PersistenceService.savePresentations(presentations)
    }
    private static let presentationsKey = "presentations"
    private static let autoSaveInterval: TimeInterval = 2.0 // Auto-save every 2 seconds

    // MARK: - Presentation Persistence
    static func loadPresentations() -> [Presentation] {
        guard let data = UserDefaults.standard.data(forKey: presentationsKey) else { return [] }
        do {
            let presentations = try JSONDecoder().decode([Presentation].self, from: data)
            return presentations
        } catch {
            print("Error loading presentations: \(error)")
            return []
        }
    }

    static func savePresentations(_ presentations: [Presentation]) {
        do {
            let data = try JSONEncoder().encode(presentations)
            UserDefaults.standard.set(data, forKey: presentationsKey)
            print("✅ Präsentationen gespeichert (\(presentations.count) Präsentationen)")
        } catch {
            print("❌ Error saving presentations: \(error)")
        }
    }

    // MARK: - Auto-Save with Debouncing
    private static var autoSaveTimer: Timer?

    static func scheduleAutoSave(_ presentations: [Presentation]) {
        autoSaveTimer?.invalidate()
        autoSaveTimer = Timer.scheduledTimer(withTimeInterval: autoSaveInterval, repeats: false) { _ in
            savePresentations(presentations)
        }
    }

    // MARK: - Notes-specific functions
    static func exportNotesAsText(for presentation: Presentation) -> String {
        var exportText = "# Notizen für: \(presentation.fileName)\n\n"

        for (index, slide) in presentation.slides.enumerated() {
            exportText += "## Folie \(index + 1)\n"
            if !slide.notes.isEmpty {
                exportText += slide.notes + "\n\n"
            } else {
                exportText += "(Keine Notizen)\n\n"
            }
        }

        exportText += "---\n"
        exportText += "Exportiert am: \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))\n"

        return exportText
    }

    static func clearAllNotes(for presentation: inout Presentation) {
        for index in presentation.slides.indices {
            presentation.slides[index].notes = ""
        }
    }

    static func copyNotesFromSlide(from sourceIndex: Int, to targetIndex: Int, in presentation: inout Presentation) {
        guard presentation.slides.indices.contains(sourceIndex),
              presentation.slides.indices.contains(targetIndex) else { return }

        presentation.slides[targetIndex].notes = presentation.slides[sourceIndex].notes
    }
}
