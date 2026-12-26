import SwiftUI

struct ModernSlideOverviewView: View {
    @EnvironmentObject private var state: PresentationState
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var selectedSlides: Set<Int> = []
    @State private var showingBulkActions = false
    @State private var gridColumns = 3

    private var filteredSlides: [(index: Int, slide: Slide)] {
        guard let presentation = state.activePresentation else { return [] }

        let slides = presentation.slides.enumerated().map { (index: $0, slide: $1) }

        if searchText.isEmpty {
            return slides
        } else {
            return slides.filter { slide in
                slide.slide.content.localizedCaseInsensitiveContains(searchText) ||
                slide.slide.notes.localizedCaseInsensitiveContains(searchText)
            }
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header with search and controls
                headerView

                // Grid view
                if filteredSlides.isEmpty {
                    emptyStateView
                } else {
                    slideGridView
                }
            }
            .navigationBarHidden(true)
            .background(Color(.systemGroupedBackground))
        }
    }

    // MARK: - Header View
    private var headerView: some View {
        VStack(spacing: 16) {
            // Top bar
            HStack {
                Button("Close") {
                    dismiss()
                }
                .font(.headline)

                Spacer()

                Text("Slide Overview")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Menu {
                    Button(action: { gridColumns = 2 }) {
                        Label("2 Columns", systemImage: gridColumns == 2 ? "checkmark" : "")
                    }
                    Button(action: { gridColumns = 3 }) {
                        Label("3 Columns", systemImage: gridColumns == 3 ? "checkmark" : "")
                    }
                    Button(action: { gridColumns = 4 }) {
                        Label("4 Columns", systemImage: gridColumns == 4 ? "checkmark" : "")
                    }
                } label: {
                    Image(systemName: "square.grid.3x3")
                        .font(.headline)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Search slides and notes...", text: $searchText)
                    .textFieldStyle(.plain)

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 20)

            // Statistics bar
            statisticsBar
        }
        .padding(.bottom, 8)
        .background(.regularMaterial)
    }

    private var statisticsBar: some View {
        HStack(spacing: 20) {
            StatItem(
                icon: "doc.text",
                value: "\(state.activePresentation?.slides.count ?? 0)",
                label: "Total Slides"
            )

            StatItem(
                icon: "location",
                value: "\(state.currentSlideIndex + 1)",
                label: "Current"
            )

            StatItem(
                icon: "note.text",
                value: "\(notesCount)",
                label: "With Notes"
            )

            StatItem(
                icon: "clock",
                value: formatTime(state.elapsedTime),
                label: "Time"
            )

            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private var notesCount: Int {
        state.activePresentation?.slides.filter { !$0.notes.isEmpty }.count ?? 0
    }

    // MARK: - Slide Grid View
    private var slideGridView: some View {
        ScrollView {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: gridColumns),
                spacing: 12
            ) {
                ForEach(filteredSlides, id: \.index) { item in
                    SlideOverviewCard(
                        slide: item.slide,
                        index: item.index,
                        isCurrentSlide: item.index == state.currentSlideIndex,
                        isSelected: selectedSlides.contains(item.index),
                        onTap: {
                            state.goToSlide(item.index)
                            dismiss()
                        },
                        onSelect: {
                            if selectedSlides.contains(item.index) {
                                selectedSlides.remove(item.index)
                            } else {
                                selectedSlides.insert(item.index)
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 100)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "magnifyingglass")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(.secondary)

            VStack(spacing: 8) {
                Text("No Results")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("No slides found for '\(searchText)'")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button(action: { searchText = "" }) {
                Text("Clear Search")
                    .foregroundColor(.blue)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(.blue.opacity(0.1))
                    .clipShape(Capsule())
            }

            Spacer()
        }
    }

    // MARK: - Helper Functions
    private func formatTime(_ timeInterval: TimeInterval) -> String {
        let minutes = Int(timeInterval) / 60
        let seconds = Int(timeInterval) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - Slide Overview Card
struct SlideOverviewCard: View {
    let slide: Slide
    let index: Int
    let isCurrentSlide: Bool
    let isSelected: Bool
    let onTap: () -> Void
    let onSelect: () -> Void

    @State private var showingNotes = false

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                // Slide preview
                ZStack {
                    EnhancedSlideView(
                        htmlContent: slide.content,
                        isPreview: true,
                        availableSize: CGSize(width: 200, height: 150)
                    )
                    .aspectRatio(4/3, contentMode: .fit)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                    // Current slide indicator
                    if isCurrentSlide {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.blue, lineWidth: 3)

                        VStack {
                            HStack {
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.blue)
                                    .background(.white)
                                    .clipShape(Circle())
                                    .padding(8)
                            }
                            Spacer()
                        }
                    }

                    // Selection indicator
                    if isSelected {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.blue.opacity(0.3))

                        VStack {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.blue)
                                    .background(.white)
                                    .clipShape(Circle())
                                    .padding(8)
                                Spacer()
                            }
                            Spacer()
                        }
                    }
                }

                // Slide info
                VStack(spacing: 8) {
                    HStack {
                        Text("Slide \(index + 1)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)

                        Spacer()

                        if !slide.notes.isEmpty {
                            Button(action: { showingNotes.toggle() }) {
                                Image(systemName: "note.text")
                                    .font(.caption)
                                    .foregroundColor(.blue)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Notes preview (if showing)
                    if showingNotes && !slide.notes.isEmpty {
                        Text(slide.notes)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(.gray.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .scaleEffect(isCurrentSlide ? 1.05 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isCurrentSlide)
        .contextMenu {
            Button(action: onTap) {
                Label("Go to Slide", systemImage: "arrow.right.circle")
            }

            Button(action: onSelect) {
                Label(isSelected ? "Deselect" : "Select", systemImage: isSelected ? "checkmark.circle" : "circle")
            }

            if !slide.notes.isEmpty {
                Button(action: { showingNotes.toggle() }) {
                    Label(showingNotes ? "Hide Notes" : "Show Notes", systemImage: "note.text")
                }
            }
        }
    }
}

// MARK: - Stat Item
struct StatItem: View {
    let icon: String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(.blue)

                Text(value)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
            }

            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    ModernSlideOverviewView()
        .environmentObject({
            let state = PresentationState()
            state.setActivePresentation(Presentation(
                fileName: "Sample Presentation",
                slides: [
                    Slide(content: "<h1>Slide 1</h1><p>Content here</p>", notes: "These are notes for slide 1"),
                    Slide(content: "<h1>Slide 2</h1><p>More content</p>"),
                    Slide(content: "<h1>Slide 3</h1><p>Even more content</p>", notes: "Notes for slide 3")
                ]
            ))
            return state
        }())
}
