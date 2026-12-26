
import Foundation
import CoreGraphics
import SwiftUI

// Defines the type of a UI component in the presentation view.
enum ComponentType: String, Codable, CaseIterable, Identifiable {
    // Core Presentation Components
    case mainSlide
    case nextSlidePreview
    case notesPanel
    case timer
    case progressBar
    case slideCounter

    // Navigation Controls
    case nextButton
    case previousButton
    case playPauseButton
    case jumpToSlideButton
    case fullscreenButton

    // Drawing Tools
    case pencilTool
    case eraserTool
    case highlighterTool
    case laserPointer
    case drawingPalette

    // Interactive Tools
    case zoomControls
    case pageOverview
    case bookmarks
    case searchBox
    case menuButton

    // Status & Info
    case batteryIndicator
    case connectionStatus
    case speakerNotes
    case slideNotes
    case audienceView

    var id: String { self.rawValue }

    var category: ComponentCategory {
        switch self {
        case .mainSlide, .nextSlidePreview, .notesPanel, .timer, .progressBar, .slideCounter:
            return .presentation
        case .nextButton, .previousButton, .playPauseButton, .jumpToSlideButton, .fullscreenButton:
            return .navigation
        case .pencilTool, .eraserTool, .highlighterTool, .laserPointer, .drawingPalette:
            return .drawing
        case .zoomControls, .pageOverview, .bookmarks, .searchBox, .menuButton:
            return .interactive
        case .batteryIndicator, .connectionStatus, .speakerNotes, .slideNotes, .audienceView:
            return .status
        }
    }

    var defaultName: String {
        switch self {
        // Core Presentation
        case .mainSlide: return "Main Slide"
        case .nextSlidePreview: return "Next Slide Preview"
        case .notesPanel: return "Notes Panel"
        case .timer: return "Timer"
        case .progressBar: return "Progress Bar"
        case .slideCounter: return "Slide Counter"

        // Navigation Controls
        case .nextButton: return "Next Button"
        case .previousButton: return "Previous Button"
        case .playPauseButton: return "Play/Pause"
        case .jumpToSlideButton: return "Jump to Slide"
        case .fullscreenButton: return "Fullscreen"

        // Drawing Tools
        case .pencilTool: return "Pencil Tool"
        case .eraserTool: return "Eraser"
        case .highlighterTool: return "Highlighter"
        case .laserPointer: return "Laser Pointer"
        case .drawingPalette: return "Drawing Palette"

        // Interactive Tools
        case .zoomControls: return "Zoom Controls"
        case .pageOverview: return "Page Overview"
        case .bookmarks: return "Bookmarks"
        case .searchBox: return "Search"
        case .menuButton: return "Menu"

        // Status & Info
        case .batteryIndicator: return "Battery"
        case .connectionStatus: return "Connection"
        case .speakerNotes: return "Speaker Notes"
        case .slideNotes: return "Slide Notes"
        case .audienceView: return "Audience View"
        }
    }

    var systemImage: String {
        switch self {
        // Core Presentation
        case .mainSlide: return "rectangle.inset.filled"
        case .nextSlidePreview: return "rectangle.stack"
        case .notesPanel: return "note.text"
        case .timer: return "clock"
        case .progressBar: return "chart.line.uptrend.xyaxis"
        case .slideCounter: return "number"

        // Navigation Controls
        case .nextButton: return "chevron.right.circle.fill"
        case .previousButton: return "chevron.left.circle.fill"
        case .playPauseButton: return "play.circle.fill"
        case .jumpToSlideButton: return "list.number"
        case .fullscreenButton: return "arrow.up.left.and.arrow.down.right"

        // Drawing Tools
        case .pencilTool: return "pencil.tip"
        case .eraserTool: return "eraser.fill"
        case .highlighterTool: return "highlighter"
        case .laserPointer: return "target"
        case .drawingPalette: return "paintpalette.fill"

        // Interactive Tools
        case .zoomControls: return "magnifyingglass.circle"
        case .pageOverview: return "grid.circle"
        case .bookmarks: return "bookmark.circle"
        case .searchBox: return "magnifyingglass"
        case .menuButton: return "line.3.horizontal.circle"

        // Status & Info
        case .batteryIndicator: return "battery.100"
        case .connectionStatus: return "wifi.circle"
        case .speakerNotes: return "person.wave.2"
        case .slideNotes: return "note.text.badge.plus"
        case .audienceView: return "eye.circle"
        }
    }

    var isInteractive: Bool {
        switch self {
        case .mainSlide, .nextSlidePreview, .notesPanel, .timer, .progressBar, .slideCounter,
             .batteryIndicator, .connectionStatus, .speakerNotes, .slideNotes, .audienceView:
            return false
        default:
            return true
        }
    }

    var allowsCustomization: Bool {
        switch self {
        case .batteryIndicator, .connectionStatus:
            return false // System indicators shouldn't be customized
        default:
            return true
        }
    }
}

enum ComponentCategory: String, CaseIterable {
    case presentation = "Presentation"
    case navigation = "Navigation"
    case drawing = "Drawing Tools"
    case interactive = "Interactive"
    case status = "Status & Info"

    var color: Color {
        switch self {
        case .presentation: return .blue
        case .navigation: return .green
        case .drawing: return .orange
        case .interactive: return .purple
        case .status: return .gray
        }
    }

    var icon: String {
        switch self {
        case .presentation: return "rectangle.3.group"
        case .navigation: return "arrow.left.arrow.right"
        case .drawing: return "pencil.and.outline"
        case .interactive: return "hand.tap"
        case .status: return "info.circle"
        }
    }
}

// Represents a single customizable component in the presentation layout.
struct LayoutComponent: Codable, Identifiable, Equatable {
    var id = UUID()
    let componentType: ComponentType

    // Frame is stored as normalized coordinates (0.0 to 1.0)
    // This makes the layout independent of screen resolution.
    var frame: CGRect

    var isVisible: Bool = true
    var zIndex: Double = 0 // For layering

    static func == (lhs: LayoutComponent, rhs: LayoutComponent) -> Bool {
        lhs.id == rhs.id
    }
}

// Represents a named layout preset.
struct LayoutPreset: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var components: [LayoutComponent]

    static func == (lhs: LayoutPreset, rhs: LayoutPreset) -> Bool {
        lhs.id == rhs.id
    }
}
