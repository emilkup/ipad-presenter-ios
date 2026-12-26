
import Foundation
import Combine
import CoreGraphics

class LayoutManager: ObservableObject {
    static let shared = LayoutManager()

    @Published var currentLayout: [LayoutComponent] = []
    @Published var presets: [LayoutPreset] = []

    private let layoutsKey = "presentationLayouts_v2"
    private let presetsKey = "presentationPresets_v2"

    private var cancellables = Set<AnyCancellable>()

    private init() {
        loadLayouts()
        loadPresets()

        // Auto-save any changes to the current layout
        $currentLayout
            .debounce(for: .seconds(0.5), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveLayouts()
            }
            .store(in: &cancellables)
    }

    // MARK: - Layout Management

    func loadLayouts() {
        if let data = UserDefaults.standard.data(forKey: layoutsKey) {
            if let decodedLayouts = try? JSONDecoder().decode([LayoutComponent].self, from: data) {
                self.currentLayout = decodedLayouts
                return
            }
        }
        // If no saved layout, load default
        self.currentLayout = createDefaultLayout()
    }

    func saveLayouts() {
        if let encoded = try? JSONEncoder().encode(currentLayout) {
            UserDefaults.standard.set(encoded, forKey: layoutsKey)
        }
    }

    func updateComponent(_ component: LayoutComponent) {
        if let index = currentLayout.firstIndex(where: { $0.id == component.id }) {
            currentLayout[index] = component
        }
    }

    func component(for type: ComponentType) -> LayoutComponent? {
        currentLayout.first { $0.componentType == type }
    }

    // MARK: - Preset Management

    func loadPresets() {
        if let data = UserDefaults.standard.data(forKey: presetsKey) {
            if let decodedPresets = try? JSONDecoder().decode([LayoutPreset].self, from: data) {
                self.presets = decodedPresets
                return
            }
        }
        self.presets = createDefaultPresets()
    }

    func savePresets() {
        if let encoded = try? JSONEncoder().encode(presets) {
            UserDefaults.standard.set(encoded, forKey: presetsKey)
        }
    }

    func saveCurrentLayoutAsPreset(name: String) {
        let newPreset = LayoutPreset(name: name, components: currentLayout)
        presets.append(newPreset)
        savePresets()
    }

    func applyPreset(_ preset: LayoutPreset) {
        self.currentLayout = preset.components
    }

    func deletePreset(_ preset: LayoutPreset) {
        presets.removeAll { $0.id == preset.id }
        savePresets()
    }

    // MARK: - Default Layouts

    // Never rearrange a custom layout or write the phone layout to preferences.
    var usesDefaultLayout: Bool {
        let standard = createDefaultLayout()
        return currentLayout.count == standard.count && zip(currentLayout, standard).allSatisfy {
            $0.componentType == $1.componentType && $0.isVisible == $1.isVisible
                && $0.frame == $1.frame && $0.zIndex == $1.zIndex
        }
    }

    private func createDefaultLayout() -> [LayoutComponent] {
        // This would be the 'Modern' layout from the old system
        return [
            LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0.05, y: 0.05, width: 0.6, height: 0.9)),
            LayoutComponent(componentType: .nextSlidePreview, frame: CGRect(x: 0.7, y: 0.05, width: 0.25, height: 0.2), isVisible: true),
            LayoutComponent(componentType: .notesPanel, frame: CGRect(x: 0.7, y: 0.3, width: 0.25, height: 0.65), isVisible: true),
            LayoutComponent(componentType: .timer, frame: CGRect(x: 0.05, y: 0.95, width: 0.15, height: 0.05), isVisible: false),
            LayoutComponent(componentType: .progressBar, frame: CGRect(x: 0.0, y: 0.0, width: 1.0, height: 0.02), isVisible: true),
            LayoutComponent(componentType: .slideCounter, frame: CGRect(x: 0.9, y: 0.95, width: 0.1, height: 0.05), isVisible: false)
        ]
    }

    private func createDefaultPresets() -> [LayoutPreset] {
        let classic = LayoutPreset(name: "Classic", components: [
            LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0.05, y: 0.05, width: 0.6, height: 0.7)),
            LayoutComponent(componentType: .nextSlidePreview, frame: CGRect(x: 0.7, y: 0.05, width: 0.25, height: 0.2)),
            LayoutComponent(componentType: .notesPanel, frame: CGRect(x: 0.05, y: 0.8, width: 0.9, height: 0.15)),
            LayoutComponent(componentType: .timer, frame: CGRect(x: 0.7, y: 0.3, width: 0.25, height: 0.05), isVisible: true),
            LayoutComponent(componentType: .progressBar, frame: CGRect(x: 0.0, y: 0.0, width: 1.0, height: 0.02), isVisible: true),
            LayoutComponent(componentType: .slideCounter, frame: CGRect(x: 0.7, y: 0.4, width: 0.25, height: 0.05), isVisible: true)
        ])

        let modern = LayoutPreset(name: "Modern", components: createDefaultLayout())

        let fullScreen = LayoutPreset(name: "Full Screen", components: [
            LayoutComponent(componentType: .mainSlide, frame: CGRect(x: 0, y: 0, width: 1, height: 1)),
            LayoutComponent(componentType: .nextSlidePreview, frame: .zero, isVisible: false),
            LayoutComponent(componentType: .notesPanel, frame: .zero, isVisible: false),
            LayoutComponent(componentType: .timer, frame: .zero, isVisible: false),
            LayoutComponent(componentType: .progressBar, frame: .zero, isVisible: false),
            LayoutComponent(componentType: .slideCounter, frame: .zero, isVisible: false)
        ])

        return [classic, modern, fullScreen]
    }
}
