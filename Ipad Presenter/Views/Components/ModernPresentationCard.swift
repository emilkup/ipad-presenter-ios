import SwiftUI

struct ModernPresentationCard: View {
    let presentation: Presentation
    let isActive: Bool
    let onTap: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void
    let onDuplicate: () -> Void
    let onExportNotes: () -> Void

    @State private var showingMenu = false
    @State private var isHovered = false

    private var notesCount: Int {
        presentation.slides.filter { !$0.notes.isEmpty }.count
    }

    private var slideCount: Int {
        presentation.slides.count
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                // Preview Section
                previewSection

                // Content Section
                contentSection
            }
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.regularMaterial)
                .stroke(isActive ? .blue : .clear, lineWidth: 2)
                .shadow(
                    color: isActive ? .blue.opacity(0.3) : .black.opacity(0.1),
                    radius: isActive ? 12 : 8,
                    x: 0,
                    y: isActive ? 6 : 4
                )
        )
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHovered)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isActive)
        .onHover { hovering in
            isHovered = hovering
        }
        .contextMenu {
            contextMenuItems
        }
    }

    private var previewSection: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    .blue.opacity(0.6),
                    .purple.opacity(0.4),
                    .pink.opacity(0.3)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Slide preview (if available)
            if let firstSlide = presentation.slides.first {
                EnhancedSlideView(
                    htmlContent: firstSlide.content,
                    isPreview: true,
                    availableSize: CGSize(width: 280, height: 160)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                )
            } else {
                // Fallback icon
                Image(systemName: "doc.text")
                    .font(.system(size: 48, weight: .light))
                    .foregroundColor(.white.opacity(0.8))
            }

            // Active indicator
            if isActive {
                VStack {
                    HStack {
                        Spacer()
                        Image(systemName: "play.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                            .background(.blue)
                            .clipShape(Circle())
                            .padding(12)
                    }
                    Spacer()
                }
            }

            // Menu button
            VStack {
                HStack {
                    Spacer()
                    Button(action: { showingMenu = true }) {
                        Image(systemName: "ellipsis.circle.fill")
                            .font(.title3)
                            .foregroundColor(.white)
                            .background(.black.opacity(0.3))
                            .clipShape(Circle())
                    }
                    .padding(12)
                }
                Spacer()
            }
        }
        .frame(height: 180)
        .clipShape(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .confirmationDialog("Presentation Options", isPresented: $showingMenu) {
            contextMenuItems
        }
    }

    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Title
            HStack {
                Text(presentation.fileName)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Spacer()
            }

            // Statistics
            HStack(spacing: 16) {
                StatisticItem(
                    icon: "doc.text",
                    value: "\(slideCount)",
                    label: slideCount == 1 ? "slide" : "slides"
                )

                if notesCount > 0 {
                    StatisticItem(
                        icon: "note.text",
                        value: "\(notesCount)",
                        label: notesCount == 1 ? "note" : "notes"
                    )
                }

                Spacer()

                // Quick action buttons
                HStack(spacing: 8) {
                    QuickActionButton(
                        icon: "play.fill",
                        action: onTap
                    )

                    QuickActionButton(
                        icon: "square.and.arrow.up",
                        action: onExportNotes
                    )
                }
            }
        }
        .padding(16)
    }

    @ViewBuilder
    private var contextMenuItems: some View {
        Button(action: onTap) {
            Label("Start Presentation", systemImage: "play.fill")
        }

        Divider()

        Button(action: onRename) {
            Label("Rename", systemImage: "pencil")
        }

        Button(action: onDuplicate) {
            Label("Duplicate", systemImage: "doc.on.doc")
        }

        Button(action: onExportNotes) {
            Label("Export Notes", systemImage: "square.and.arrow.up")
        }

        Divider()

        Button(role: .destructive, action: onDelete) {
            Label("Delete", systemImage: "trash")
        }
    }
}

struct StatisticItem: View {
    let icon: String
    let value: String
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.primary)

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct QuickActionButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.blue)
                .frame(width: 28, height: 28)
                .background(.blue.opacity(0.1))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - List Item View
struct ModernPresentationListItem: View {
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

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Thumbnail
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.blue.opacity(0.1))
                        .frame(width: 60, height: 40)

                    if let firstSlide = presentation.slides.first {
                        EnhancedSlideView(
                            htmlContent: firstSlide.content,
                            isPreview: true,
                            availableSize: CGSize(width: 60, height: 40)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                        Image(systemName: "doc.text")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }

                    if isActive {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.blue, lineWidth: 2)
                    }
                }

                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(presentation.fileName)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    HStack(spacing: 12) {
                        Text("\(presentation.slides.count) slides")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        if notesCount > 0 {
                            Text("\(notesCount) notes")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Spacer()

                // Action buttons
                HStack(spacing: 8) {
                    if isActive {
                        Image(systemName: "play.circle.fill")
                            .font(.title3)
                            .foregroundColor(.blue)
                    }

                    Button(action: { showingMenu = true }) {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isActive ? .blue.opacity(0.1) : .clear)
        )
        .confirmationDialog("Presentation Options", isPresented: $showingMenu) {
            Button(action: onTap) {
                Label("Start Presentation", systemImage: "play.fill")
            }

            Button(action: onRename) {
                Label("Rename", systemImage: "pencil")
            }

            Button(action: onDuplicate) {
                Label("Duplicate", systemImage: "doc.on.doc")
            }

            Button(action: onExportNotes) {
                Label("Export Notes", systemImage: "square.and.arrow.up")
            }

            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

// MARK: - Compact Row View
struct CompactPresentationRow: View {
    let presentation: Presentation
    let isActive: Bool
    let onTap: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    @State private var showingMenu = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Status indicator
                Circle()
                    .fill(isActive ? .blue : .gray.opacity(0.3))
                    .frame(width: 8, height: 8)

                // Title
                Text(presentation.fileName)
                    .font(.body)
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Spacer()

                // Slide count
                Text("\(presentation.slides.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.gray.opacity(0.1))
                    .clipShape(Capsule())

                // Menu
                Button(action: { showingMenu = true }) {
                    Image(systemName: "ellipsis")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
        .background(
            Rectangle()
                .fill(isActive ? .blue.opacity(0.05) : .clear)
        )
        .confirmationDialog("Options", isPresented: $showingMenu) {
            Button(action: onTap) {
                Label("Start", systemImage: "play.fill")
            }

            Button(action: onRename) {
                Label("Rename", systemImage: "pencil")
            }

            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        ModernPresentationCard(
            presentation: Presentation(
                fileName: "Sample Presentation",
                slides: [
                    Slide(content: "<h1>Hello World</h1>", notes: "First slide notes"),
                    Slide(content: "<h2>Second Slide</h2>")
                ]
            ),
            isActive: false,
            onTap: {},
            onRename: {},
            onDelete: {},
            onDuplicate: {},
            onExportNotes: {}
        )
        .frame(width: 320)

        ModernPresentationListItem(
            presentation: Presentation(
                fileName: "Another Presentation",
                slides: [
                    Slide(content: "<h1>Test</h1>")
                ]
            ),
            isActive: true,
            onTap: {},
            onRename: {},
            onDelete: {},
            onDuplicate: {},
            onExportNotes: {}
        )
    }
    .padding()
}
