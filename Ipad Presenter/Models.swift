import Foundation

// 1. Codable Conformance: Both structs now conform to Codable, allowing them to be easily encoded to and decoded from data formats like JSON. This is the foundation for saving them to UserDefaults.
// 2. Equatable Conformance: This allows us to compare instances of the structs, which is useful for things like checking for duplicates or detecting changes in SwiftUI views.
// 3. Explicit initializers: Custom initializers are provided to ensure that new instances can be created with default values (like a new UUID or empty notes) while still satisfying the requirements for Codable.

struct Presentation: Identifiable, Equatable, Codable {
    let id: UUID
    var fileName: String
    var slides: [Slide]
    var createdDate: Date
    var modifiedDate: Date
    var isFavorite: Bool
    var tags: [String]
    var category: PresentationCategory
    var estimatedDuration: TimeInterval
    var lastPresentedDate: Date?
    var presentationCount: Int
    var thumbnailData: Data?
    var theme: PresentationTheme
    var settings: PresentationSettings

    init(id: UUID = UUID(), fileName: String, slides: [Slide]) {
        self.id = id
        self.fileName = fileName
        self.slides = slides
        self.createdDate = Date()
        self.modifiedDate = Date()
        self.isFavorite = false
        self.tags = []
        self.category = .business
        self.estimatedDuration = TimeInterval(slides.count * 60) // 1 minute per slide
        self.lastPresentedDate = nil
        self.presentationCount = 0
        self.thumbnailData = nil
        self.theme = .modern
        self.settings = PresentationSettings()
    }

    mutating func updateModifiedDate() {
        self.modifiedDate = Date()
    }

    mutating func incrementPresentationCount() {
        self.presentationCount += 1
        self.lastPresentedDate = Date()
    }
}

enum PresentationCategory: String, CaseIterable, Codable {
    case all = "All"
    case business = "Business"
    case education = "Education"
    case personal = "Personal"
    case marketing = "Marketing"
    case research = "Research"
    case training = "Training"
    case other = "Other"

    var icon: String {
        switch self {
        case .all: return "list.bullet"
        case .business: return "briefcase.fill"
        case .education: return "graduationcap.fill"
        case .personal: return "person.fill"
        case .marketing: return "megaphone.fill"
        case .research: return "flask.fill"
        case .training: return "book.fill"
        case .other: return "folder.fill"
        }
    }

    var systemImage: String {
        return icon
    }

    var color: String {
        switch self {
        case .all: return "gray"
        case .business: return "blue"
        case .education: return "green"
        case .personal: return "purple"
        case .marketing: return "orange"
        case .research: return "red"
        case .training: return "indigo"
        case .other: return "gray"
        }
    }
}

enum PresentationTheme: String, CaseIterable, Codable {
    case modern = "Modern"
    case classic = "Classic"
    case minimal = "Minimal"
    case dark = "Dark"
    case colorful = "Colorful"
    case professional = "Professional"

    var primaryColor: String {
        switch self {
        case .modern: return "blue"
        case .classic: return "brown"
        case .minimal: return "gray"
        case .dark: return "black"
        case .colorful: return "rainbow"
        case .professional: return "navy"
        }
    }
}

struct PresentationSettings: Codable, Equatable {
    var autoAdvanceEnabled: Bool = false
    var autoAdvanceInterval: TimeInterval = 30.0
    var showSlideNumbers: Bool = true
    var showTimer: Bool = true
    var enableLaserPointer: Bool = true
    var enableDrawing: Bool = true
    var slideTransition: SlideTransition = .fade
    var backgroundMusic: String?
    var voiceoverEnabled: Bool = false
    var remoteControlEnabled: Bool = true
}

enum SlideTransition: String, CaseIterable, Codable {
    case none = "None"
    case fade = "Fade"
    case slide = "Slide"
    case push = "Push"
    case flip = "Flip"
    case cube = "Cube"
    case dissolve = "Dissolve"

    var duration: TimeInterval {
        switch self {
        case .none: return 0.0
        case .fade, .dissolve: return 0.5
        case .slide, .push: return 0.3
        case .flip, .cube: return 0.8
        }
    }
}

struct Slide: Identifiable, Equatable, Codable {
    let id: UUID
    let content: String
    var notes: String
    var duration: TimeInterval
    var thumbnailData: Data?
    var animations: [SlideAnimation]
    var voiceoverScript: String
    var drawingData: Data?
    var bookmarks: [SlideBookmark]
    var metadata: SlideMetadata

    init(id: UUID = UUID(), content: String, notes: String = "") {
        self.id = id
        self.content = content
        self.notes = notes
        self.duration = 60.0 // Default 1 minute per slide
        self.thumbnailData = nil
        self.animations = []
        self.voiceoverScript = ""
        self.drawingData = nil
        self.bookmarks = []
        self.metadata = SlideMetadata()
    }
}

struct SlideAnimation: Identifiable, Codable, Equatable {
    let id: UUID
    var type: AnimationType
    var delay: TimeInterval
    var duration: TimeInterval
    var element: String // CSS selector or element ID

    init(id: UUID = UUID(), type: AnimationType, delay: TimeInterval, duration: TimeInterval, element: String) {
        self.id = id
        self.type = type
        self.delay = delay
        self.duration = duration
        self.element = element
    }

    enum AnimationType: String, CaseIterable, Codable {
        case fadeIn = "Fade In"
        case slideInLeft = "Slide In Left"
        case slideInRight = "Slide In Right"
        case slideInUp = "Slide In Up"
        case slideInDown = "Slide In Down"
        case zoomIn = "Zoom In"
        case bounceIn = "Bounce In"
        case rotateIn = "Rotate In"
    }
}

struct SlideBookmark: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var timestamp: TimeInterval
    var color: String
    var notes: String

    init(id: UUID = UUID(), title: String, timestamp: TimeInterval, color: String, notes: String) {
        self.id = id
        self.title = title
        self.timestamp = timestamp
        self.color = color
        self.notes = notes
    }
}

struct SlideMetadata: Codable, Equatable {
    var keywords: [String] = []
    var difficulty: DifficultyLevel = .medium
    var estimatedReadingTime: TimeInterval = 30.0
    var interactionPoints: [InteractionPoint] = []

    enum DifficultyLevel: String, CaseIterable, Codable {
        case beginner = "Beginner"
        case medium = "Medium"
        case advanced = "Advanced"
        case expert = "Expert"
    }
}

struct InteractionPoint: Identifiable, Codable, Equatable {
    let id: UUID
    var x: Double
    var y: Double
    var type: InteractionType
    var content: String

    init(id: UUID = UUID(), x: Double, y: Double, type: InteractionType, content: String) {
        self.id = id
        self.x = x
        self.y = y
        self.type = type
        self.content = content
    }

    enum InteractionType: String, CaseIterable, Codable {
        case hotspot = "Hotspot"
        case annotation = "Annotation"
        case quiz = "Quiz"
        case poll = "Poll"
    }
}
