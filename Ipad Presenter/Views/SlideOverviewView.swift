import SwiftUI

struct SlideOverviewView: View {
    @EnvironmentObject private var state: PresentationState
    @Environment(\.presentationMode) var presentationMode
    let onSave: () -> Void

    @State private var editMode: EditMode = .inactive

    var body: some View {
        NavigationView {
            VStack {
                if let presentation = state.activePresentation {
                    List {
                        ForEach(Array(presentation.slides.enumerated()), id: \.element.id) { index, slide in
                            SlideRowView(
                                slide: slide,
                                index: index,
                                isCurrentSlide: index == state.currentSlideIndex,
                                onTap: {
                                    state.goToSlide(index)
                                    presentationMode.wrappedValue.dismiss()
                                }
                            )
                        }
                        .onDelete(perform: deleteSlides)
                        .onMove(perform: moveSlides)
                    }
                    .environment(\.editMode, $editMode)
                    .listStyle(InsetGroupedListStyle())
                } else {
                    Text("Keine Präsentation aktiv")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Slide-Übersicht")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Fertig") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(editMode == .inactive ? "Bearbeiten" : "Fertig") {
                        withAnimation {
                            editMode = editMode == .inactive ? .active : .inactive
                        }
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func deleteSlides(at offsets: IndexSet) {
        guard var presentation = state.activePresentation else { return }

        // Don't allow deletion if only one slide remains
        if presentation.slides.count <= 1 {
            return
        }

        // Remember current slide ID
        let currentSlideId = presentation.slides[state.currentSlideIndex].id

        // Remove slides
        presentation.slides.remove(atOffsets: offsets)

        // Update current slide index
        if let newIndex = presentation.slides.firstIndex(where: { $0.id == currentSlideId }) {
            state.currentSlideIndex = newIndex
        } else if state.currentSlideIndex >= presentation.slides.count {
            state.currentSlideIndex = max(0, presentation.slides.count - 1)
        }

        // Update active presentation
        state.activePresentation = presentation
        onSave()
    }

    private func moveSlides(from source: IndexSet, to destination: Int) {
        state.moveSlide(from: source, to: destination)
        onSave()
    }
}

struct SlideRowView: View {
    let slide: Slide
    let index: Int
    let isCurrentSlide: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Slide number
                Text("\(index + 1)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(isCurrentSlide ? .white : .primary)
                    .frame(width: 40, height: 40)
                    .background(isCurrentSlide ? Color.blue : Color.gray.opacity(0.2))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 4) {
                    // Slide content preview (simplified)
                    Text(slideTitle)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    Text(slidePreview)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)

                    // Notes indicator
                    if !slide.notes.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "note.text")
                                .font(.caption)
                            Text("\(slide.notes.count) Zeichen")
                                .font(.caption)
                        }
                        .foregroundColor(.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(4)
                    }
                }

                Spacer()

                if isCurrentSlide {
                    Image(systemName: "play.fill")
                        .foregroundColor(.blue)
                        .font(.title3)
                }
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var slideTitle: String {
        // Extract title from HTML content (simplified)
        let content = slide.content

        // Try to find h1, h2, h3 tags
        if let titleMatch = content.range(of: "<h[1-6][^>]*>([^<]+)</h[1-6]>", options: .regularExpression) {
            let titleHTML = String(content[titleMatch])
            let titleText = titleHTML.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            return titleText.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Try to find title tag
        if let titleMatch = content.range(of: "<title[^>]*>([^<]+)</title>", options: .regularExpression) {
            let titleHTML = String(content[titleMatch])
            let titleText = titleHTML.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            return titleText.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return "Slide \(index + 1)"
    }

    private var slidePreview: String {
        // Extract preview text from HTML content
        let content = slide.content
        let cleanText = content.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if cleanText.count > 100 {
            return String(cleanText.prefix(100)) + "..."
        }
        return cleanText.isEmpty ? "Leere Folie" : cleanText
    }
}

#Preview {
    SlideOverviewView(onSave: {})
        .environmentObject(PresentationState())
}
