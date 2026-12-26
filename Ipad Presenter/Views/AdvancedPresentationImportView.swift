import SwiftUI
import UniformTypeIdentifiers

struct AdvancedPresentationImportView: View {
    @State private var isImporting = false
    @State private var importProgress: Double = 0.0
    @State private var importedFiles: [ImportedPresentation] = []
    @State private var showingPreview = false
    @State private var selectedFile: ImportedPresentation?
    @State private var supportedFormats: [ImportFormat] = ImportFormat.allCases

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Enhanced import header
                importHeader

                // File format support grid
                supportedFormatsGrid

                // Import methods
                importMethodsSection

                // Recent imports
                if !importedFiles.isEmpty {
                    recentImportsSection
                }

                Spacer()
            }
            .navigationTitle("Import Presentations")
            .navigationBarTitleDisplayMode(.large)
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: supportedContentTypes,
                allowsMultipleSelection: true
            ) { result in
                handleImportResult(result)
            }
            .sheet(item: $selectedFile) { file in
                PresentationPreviewSheet(presentation: file)
            }
        }
    }

    private var importHeader: some View {
        VStack(spacing: 16) {
            // Animated import icon
            ZStack {
                Circle()
                    .fill(.blue.opacity(0.1))
                    .frame(width: 80, height: 80)

                Image(systemName: "square.and.arrow.down.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.blue)
                    .symbolEffect(.bounce, value: isImporting)
            }

            VStack(spacing: 8) {
                Text("Import Your Presentations")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Support for PowerPoint, Keynote, PDF, and more")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            // Import progress
            if isImporting {
                VStack(spacing: 8) {
                    ProgressView(value: importProgress)
                        .progressViewStyle(LinearProgressViewStyle(tint: .blue))

                    Text("Importing presentations...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
    }

    private var supportedFormatsGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Supported Formats")
                .font(.headline)
                .fontWeight(.semibold)
                .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(supportedFormats) { format in
                        FormatSupportCard(format: format)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private var importMethodsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Import Methods")
                .font(.headline)
                .fontWeight(.semibold)
                .padding(.horizontal, 20)

            VStack(spacing: 12) {
                ImportMethodButton(
                    icon: "doc.badge.plus",
                    title: "Browse Files",
                    subtitle: "Select from Files app or iCloud",
                    color: .blue,
                    action: { isImporting = true }
                )

                ImportMethodButton(
                    icon: "link",
                    title: "Import from URL",
                    subtitle: "Download from web links",
                    color: .green,
                    action: { /* Handle URL import */ }
                )

                ImportMethodButton(
                    icon: "cloud.fill",
                    title: "Cloud Services",
                    subtitle: "Google Drive, Dropbox, OneDrive",
                    color: .purple,
                    action: { /* Handle cloud import */ }
                )

                ImportMethodButton(
                    icon: "camera.fill",
                    title: "Scan Documents",
                    subtitle: "Camera or document scanner",
                    color: .orange,
                    action: { /* Handle camera import */ }
                )
            }
            .padding(.horizontal, 20)
        }
    }

    private var recentImportsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Recent Imports")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Button("Clear All") {
                    withAnimation {
                        importedFiles.removeAll()
                    }
                }
                .font(.caption)
                .foregroundColor(.blue)
            }
            .padding(.horizontal, 20)

            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(importedFiles) { file in
                        RecentImportCard(
                            presentation: file,
                            onTap: { selectedFile = file },
                            onRemove: { removeImport(file) }
                        )
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private var supportedContentTypes: [UTType] {
        [
            .pdf,
            .powerPointPresentation,
            .keynotePresentation,
            .item // For broader file support
        ]
    }

    private func handleImportResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            Task {
                await importPresentations(from: urls)
            }
        case .failure(let error):
            // Handle import error
            print("Import failed: \(error)")
        }
    }

    private func importPresentations(from urls: [URL]) async {
        isImporting = true
        importProgress = 0.0

        for (index, url) in urls.enumerated() {
            // Simulate import process
            let presentation = ImportedPresentation(
                id: UUID(),
                name: url.lastPathComponent,
                format: ImportFormat.fromURL(url),
                size: url.fileSize,
                importDate: Date(),
                thumbnailURL: nil,
                originalURL: url
            )

            await MainActor.run {
                importedFiles.append(presentation)
                importProgress = Double(index + 1) / Double(urls.count)
            }

            // Simulate processing time
            try? await Task.sleep(nanoseconds: 500_000_000)
        }

        isImporting = false
        HapticFeedback.notification(.success)
    }

    private func removeImport(_ presentation: ImportedPresentation) {
        withAnimation {
            importedFiles.removeAll { $0.id == presentation.id }
        }
    }
}

// MARK: - Supporting Views

struct FormatSupportCard: View {
    let format: ImportFormat

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: format.systemImage)
                .font(.title2)
                .foregroundColor(format.color)
                .frame(width: 40, height: 40)
                .background(format.color.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))

            VStack(spacing: 2) {
                Text(format.name)
                    .font(.caption)
                    .fontWeight(.semibold)

                Text(format.fileExtension)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: 80)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ImportMethodButton: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                    .frame(width: 40, height: 40)
                    .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

struct RecentImportCard: View {
    let presentation: ImportedPresentation
    let onTap: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail or format icon
            RoundedRectangle(cornerRadius: 8)
                .fill(presentation.format.color.opacity(0.1))
                .frame(width: 50, height: 50)
                .overlay(
                    Image(systemName: presentation.format.systemImage)
                        .foregroundColor(presentation.format.color)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(presentation.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Text(presentation.format.name)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("•")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(presentation.size.formatted(.byteCount(style: .file)))
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("•")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(presentation.importDate.formatted(.relative(presentation: .named)))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .onTapGesture(perform: onTap)
    }
}

struct PresentationPreviewSheet: View {
    let presentation: ImportedPresentation
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            VStack {
                // Preview content would go here
                Text("Preview for \(presentation.name)")
                    .font(.headline)

                Spacer()
            }
            .navigationTitle("Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Data Models

struct ImportedPresentation: Identifiable {
    let id: UUID
    let name: String
    let format: ImportFormat
    let size: Int64
    let importDate: Date
    let thumbnailURL: URL?
    let originalURL: URL
}

enum ImportFormat: String, CaseIterable, Identifiable {
    case powerpoint = "PowerPoint"
    case keynote = "Keynote"
    case pdf = "PDF"
    case googleSlides = "Google Slides"
    case canva = "Canva"
    case prezi = "Prezi"
    case images = "Images"
    case video = "Video"

    var id: String { rawValue }

    var name: String { rawValue }

    var fileExtension: String {
        switch self {
        case .powerpoint: return ".pptx"
        case .keynote: return ".key"
        case .pdf: return ".pdf"
        case .googleSlides: return ".gslides"
        case .canva: return ".canva"
        case .prezi: return ".prezi"
        case .images: return ".jpg/.png"
        case .video: return ".mp4/.mov"
        }
    }

    var systemImage: String {
        switch self {
        case .powerpoint: return "doc.text.fill"
        case .keynote: return "play.rectangle.fill"
        case .pdf: return "doc.richtext.fill"
        case .googleSlides: return "globe"
        case .canva: return "paintpalette.fill"
        case .prezi: return "rotate.3d"
        case .images: return "photo.stack.fill"
        case .video: return "video.fill"
        }
    }

    var color: Color {
        switch self {
        case .powerpoint: return .orange
        case .keynote: return .blue
        case .pdf: return .red
        case .googleSlides: return .yellow
        case .canva: return .purple
        case .prezi: return .green
        case .images: return .pink
        case .video: return .cyan
        }
    }

    static func fromURL(_ url: URL) -> ImportFormat {
        let pathExtension = url.pathExtension.lowercased()
        switch pathExtension {
        case "pptx", "ppt": return .powerpoint
        case "key": return .keynote
        case "pdf": return .pdf
        case "jpg", "jpeg", "png", "heic": return .images
        case "mp4", "mov", "avi": return .video
        default: return .pdf
        }
    }
}

extension URL {
    var fileSize: Int64 {
        do {
            let resourceValues = try resourceValues(forKeys: [.fileSizeKey])
            return Int64(resourceValues.fileSize ?? 0)
        } catch {
            return 0
        }
    }
}

extension UTType {
    static let powerPointPresentation = UTType(filenameExtension: "pptx") ?? .item
    static let keynotePresentation = UTType(filenameExtension: "key") ?? .item
}

#Preview {
    AdvancedPresentationImportView()
}
