import SwiftUI

struct PresentationCard: View {
    let presentation: Presentation
    let isActive: Bool
    let onTap: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void
    let onDuplicate: () -> Void
    let onExportNotes: () -> Void

    @State private var showingMenu = false

    private var notesCount: Int {
        presentation.slides.filter { !$0.notes.isEmpty }.count
    }

    private var totalNotesLength: Int {
        presentation.slides.reduce(0) { $0 + $1.notes.count }
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                // Header with status indicator
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(presentation.fileName)
                            .font(.headline)
                            .foregroundColor(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Text("Created \(String(presentation.id.uuidString.prefix(8)))")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    if isActive {
                        VStack {
                            Image(systemName: "play.circle.fill")
                                .font(.title2)
                                .foregroundColor(.green)
                            Text("Active")
                                .font(.caption2)
                                .foregroundColor(.green)
                        }
                    }

                    Menu {
                        Button(action: onRename) {
                            Label("Rename", systemImage: "pencil")
                        }

                        Button(action: onDuplicate) {
                            Label("Duplicate", systemImage: "doc.on.doc")
                        }

                        if notesCount > 0 {
                            Button(action: onExportNotes) {
                                Label("Export Notes", systemImage: "square.and.arrow.up")
                            }
                        }

                        Divider()

                        Button(action: onDelete) {
                            Label("Delete", systemImage: "trash")
                        }
                        .foregroundColor(.red)
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                // Content preview area
                VStack(spacing: 12) {
                    // Slide count and preview
                    HStack {
                        Image(systemName: "doc.richtext")
                            .font(.title2)
                            .foregroundColor(.accentColor)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(presentation.slides.count) slides")
                                .font(.subheadline)
                                .fontWeight(.medium)

                            if presentation.slides.count > 0 {
                                Text("Ready to present")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()
                    }

                    // Statistics row
                    HStack(spacing: 16) {
                        // Notes indicator
                        if notesCount > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "note.text")
                                    .font(.caption)
                                Text("\(notesCount)")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.blue)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(6)
                        }

                        // Estimated duration (rough calculation)
                        let estimatedMinutes = max(1, presentation.slides.count * 2)
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.caption)
                            Text("~\(estimatedMinutes)m")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(6)

                        Spacer()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .buttonStyle(.plain)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isActive ? Color.green : Color.clear, lineWidth: 2)
        )
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        .scaleEffect(isActive ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isActive)
    }
}

// MARK: - Grid Layout for Presentations

struct PresentationGrid: View {
    let presentations: [Presentation]
    let activePresentation: Presentation?
    let onSelect: (Presentation) -> Void
    let onRename: (Presentation) -> Void
    let onDelete: (Presentation) -> Void
    let onDuplicate: (Presentation) -> Void
    let onExportNotes: (Presentation) -> Void

    private let columns = [
        GridItem(.adaptive(minimum: 300, maximum: 400), spacing: 16)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(presentations) { presentation in
                PresentationCard(
                    presentation: presentation,
                    isActive: activePresentation?.id == presentation.id,
                    onTap: { onSelect(presentation) },
                    onRename: { onRename(presentation) },
                    onDelete: { onDelete(presentation) },
                    onDuplicate: { onDuplicate(presentation) },
                    onExportNotes: { onExportNotes(presentation) }
                )
            }
        }
        .padding(.horizontal, 16)
    }
}

#Preview("PresentationCard") {
    let samplePresentation = Presentation(
        fileName: "Sample Presentation.html",
        slides: [
            Slide(content: "<h1>Slide 1</h1>", notes: "These are some notes"),
            Slide(content: "<h1>Slide 2</h1>", notes: ""),
            Slide(content: "<h1>Slide 3</h1>", notes: "More notes here")
        ]
    )

    return ScrollView {
        PresentationGrid(
            presentations: [samplePresentation],
            activePresentation: samplePresentation,
            onSelect: { _ in },
            onRename: { _ in },
            onDelete: { _ in },
            onDuplicate: { _ in },
            onExportNotes: { _ in }
        )
        .padding()
    }
}
