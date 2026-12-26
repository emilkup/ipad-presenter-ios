import SwiftUI
import UniformTypeIdentifiers
import Foundation

struct MultipleFilesOrderingView: View {
    let importedFiles: [ImportedFile]
    let onComplete: (Presentation) -> Void
    let onCancel: () -> Void

    @State private var orderedFiles: [ImportedFile]
    @State private var presentationName: String = ""
    @State private var isProcessing = false
    @State private var showError = false
    @State private var errorMessage = ""
    @Environment(\.dismiss) private var dismiss

    init(importedFiles: [ImportedFile], onComplete: @escaping (Presentation) -> Void, onCancel: @escaping () -> Void) {
        self.importedFiles = importedFiles
        self.onComplete = onComplete
        self.onCancel = onCancel
        self._orderedFiles = State(initialValue: importedFiles)

        // Generate default presentation name from files
        let fileNames = importedFiles.map { $0.name.replacingOccurrences(of: ".html", with: "") }
        if fileNames.count > 1 {
            self._presentationName = State(initialValue: "Combined Presentation")
        } else if let firstName = fileNames.first {
            self._presentationName = State(initialValue: firstName)
        } else {
            self._presentationName = State(initialValue: "New Presentation")
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                // Background
                Color(.systemBackground)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header with presentation name
                    headerSection

                    // Instructions
                    instructionsSection

                    // File ordering list
                    fileOrderingSection

                    Spacer()

                    // Action buttons
                    actionButtons
                }
            }
            .navigationTitle("Combine Files")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                    }
                    .foregroundColor(.blue)
                }
            }
        }
        .navigationViewStyle(.stack)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }

    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            // Presentation name input
            VStack(alignment: .leading, spacing: 8) {
                Text("Presentation Name")
                    .font(.headline)
                    .foregroundColor(.primary)

                TextField("Enter presentation name", text: $presentationName)
                    .textFieldStyle(.roundedBorder)
                    .font(.body)
            }

            // File count info
            HStack {
                Image(systemName: "doc.on.doc")
                    .foregroundColor(.blue)

                Text("\(orderedFiles.count) files will be combined")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()

                Text("Total slides: \(totalSlideCount)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.blue)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(.regularMaterial)
    }

    // MARK: - Instructions Section
    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "hand.draw")
                    .foregroundColor(.orange)

                Text("Drag to reorder files")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }

            Text("The files will be combined in the order shown below. Each HTML file will become slides in the final presentation.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.orange.opacity(0.1))
    }

    // MARK: - File Ordering Section
    private var fileOrderingSection: some View {
        List {
            ForEach(Array(orderedFiles.enumerated()), id: \.element.id) { index, file in
                FileOrderRow(
                    file: file,
                    index: index,
                    total: orderedFiles.count
                )
            }
            .onMove(perform: moveFiles)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        }
        .listStyle(.plain)
        .environment(\.editMode, .constant(.active))
    }

    // MARK: - Action Buttons
    private var actionButtons: some View {
        VStack(spacing: 12) {
            // Create presentation button
            Button(action: createCombinedPresentation) {
                HStack(spacing: 12) {
                    if isProcessing {
                        ProgressView()
                            .scaleEffect(0.8)
                            .tint(.white)
                    } else {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }

                    Text(isProcessing ? "Creating Presentation..." : "Create Combined Presentation")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(.blue)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(isProcessing || presentationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            // Preview button
            Button(action: previewCombinedPresentation) {
                HStack(spacing: 8) {
                    Image(systemName: "eye")
                    Text("Preview Combined Slides")
                }
                .font(.subheadline)
                .foregroundColor(.blue)
            }
            .disabled(isProcessing)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
    }

    // MARK: - Computed Properties
    private var totalSlideCount: Int {
        orderedFiles.reduce(0) { $0 + $1.slideCount }
    }

    // MARK: - Actions
    private func moveFiles(from source: IndexSet, to destination: Int) {
        orderedFiles.move(fromOffsets: source, toOffset: destination)
    }

    private func createCombinedPresentation() {
        guard !presentationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please enter a presentation name"
            showError = true
            return
        }

        isProcessing = true

        Task {
            do {
                let combinedSlides = try await combineFilesIntoSlides()
                let presentation = Presentation(
                    fileName: presentationName.trimmingCharacters(in: .whitespacesAndNewlines),
                    slides: combinedSlides
                )

                await MainActor.run {
                    isProcessing = false
                    onComplete(presentation)
                }
            } catch {
                await MainActor.run {
                    isProcessing = false
                    errorMessage = "Failed to combine files: \(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }

    private func previewCombinedPresentation() {
        // Preview functionality - create a temporary presentation to show preview
        Task {
            do {
                let combinedSlides = try await combineFilesIntoSlides()
                let tempPresentation = Presentation(
                    fileName: presentationName.trimmingCharacters(in: .whitespacesAndNewlines),
                    slides: combinedSlides
                )

                // For now, just log the preview information
                print("Preview: \(tempPresentation.fileName) with \(tempPresentation.slides.count) slides")
                for (index, slide) in tempPresentation.slides.enumerated() {
                    print("Slide \(index + 1): \(slide.content.prefix(50))...")
                }
            } catch {
                print("Preview failed: \(error.localizedDescription)")
            }
        }
    }

    private func combineFilesIntoSlides() async throws -> [Slide] {
        var allSlides: [Slide] = []
        var processingErrors: [String] = []

        guard !orderedFiles.isEmpty else {
            throw AppError.slideDecoding("No files to combine")
        }

        for (fileIndex, file) in orderedFiles.enumerated() {
            print("Processing file \(fileIndex + 1)/\(orderedFiles.count): \(file.name)")

            // Decode slides from the current file
            let slides = SlideDecoder.decode(htmlContent: file.content)
            print("Decoded \(slides.count) slides from \(file.name)")

            // Validate that we got valid slides
            guard !slides.isEmpty else {
                processingErrors.append("No slides found in \(file.name)")
                // Create a fallback slide for empty files
                let fallbackSlide = Slide(
                    content: "<h2>Empty File</h2><p>The file <em>\(file.name)</em> appears to be empty or contains no readable content.</p>",
                    notes: "Empty file: \(file.name)"
                )
                allSlides.append(fallbackSlide)
                continue
            }

            // Add file separator slide if not the first file and we have multiple files
            if fileIndex > 0 && orderedFiles.count > 1 {
                let separatorSlide = Slide(
                    content: createSeparatorSlideContent(fileName: file.name),
                    notes: "File separator: \(file.name)"
                )
                allSlides.append(separatorSlide)
            }

            // Add slides with enhanced metadata
            for (slideIndex, slide) in slides.enumerated() {
                // Validate slide content
                let slideContent = slide.content.trimmingCharacters(in: .whitespacesAndNewlines)
                let finalContent = slideContent.isEmpty ?
                    "<h3>Empty Slide</h3><p>Slide \(slideIndex + 1) from \(file.name) has no content.</p>" :
                    slideContent

                let enhancedSlide = Slide(
                    content: finalContent,
                    notes: slide.notes.isEmpty ?
                        "From \(file.name) - Slide \(slideIndex + 1)" :
                        "\(slide.notes)\n\nFrom \(file.name) - Slide \(slideIndex + 1)"
                )
                allSlides.append(enhancedSlide)
            }
        }

        // Ensure we have at least one slide
        if allSlides.isEmpty {
            let errorSlide = Slide(
                content: """
                <h1>No Content Found</h1>
                <p>Could not extract any content from the selected files.</p>
                <p>Please check that the files contain valid HTML content.</p>
                """,
                notes: "No content could be extracted from any of the imported files."
            )
            allSlides.append(errorSlide)
        }

        print("Total combined slides: \(allSlides.count)")
        if !processingErrors.isEmpty {
            print("Processing errors encountered: \(processingErrors.joined(separator: ", "))")
        }

        return allSlides
    }

    private func createSeparatorSlideContent(fileName: String) -> String {
        let cleanFileName = fileName.replacingOccurrences(of: ".html", with: "")
        return """
        <div style="
            display: flex;
            flex-direction: column;
            justify-content: center;
            align-items: center;
            height: 100vh;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            text-align: center;
            padding: 40px;
        ">
            <div style="
                background: rgba(255, 255, 255, 0.1);
                backdrop-filter: blur(10px);
                border-radius: 20px;
                padding: 40px;
                border: 1px solid rgba(255, 255, 255, 0.2);
                max-width: 600px;
                width: 100%;
            ">
                <div style="font-size: 3rem; margin-bottom: 20px;">📄</div>
                <h1 style="font-size: 2.5rem; margin-bottom: 10px; font-weight: 300;">
                    \(cleanFileName)
                </h1>
                <p style="font-size: 1.2rem; opacity: 0.8; margin: 0;">
                    Starting content from this file
                </p>
            </div>
        </div>
        """
    }
}

// MARK: - File Order Row
struct FileOrderRow: View {
    let file: ImportedFile
    let index: Int
    let total: Int

    var body: some View {
        HStack(spacing: 16) {
            // Order number
            Text("\(index + 1)")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(width: 32, height: 32)
                .background(.blue)
                .clipShape(Circle())

            // File info
            VStack(alignment: .leading, spacing: 4) {
                Text(file.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)

                HStack(spacing: 12) {
                    Label("\(file.slideCount) slides", systemImage: "doc.text")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Label(formatFileSize(file.size), systemImage: "internaldrive")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Drag indicator
            Image(systemName: "line.3.horizontal")
                .foregroundColor(.secondary)
                .font(.title3)
        }
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
        )
    }

    private func formatFileSize(_ size: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(size))
    }
}

// MARK: - Imported File Model
struct ImportedFile: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let content: String
    let size: Int
    let slideCount: Int

    init(name: String, content: String) {
        self.name = name
        self.content = content.isEmpty ? "<h1>Empty File</h1><p>The file \(name) appears to be empty or could not be read.</p>" : content
        self.size = content.utf8.count

        // Fix the slide count calculation with better error handling
        let decodedSlides = SlideDecoder.decode(htmlContent: self.content)
        self.slideCount = max(1, decodedSlides.count) // Always at least 1 slide
    }
}

#Preview {
    MultipleFilesOrderingView(
        importedFiles: [
            ImportedFile(name: "Introduction.html", content: "<h1>Introduction</h1><p>Welcome to our presentation</p>"),
            ImportedFile(name: "Main Content.html", content: "<h1>Main Content</h1><p>This is the main content</p>"),
            ImportedFile(name: "Conclusion.html", content: "<h1>Conclusion</h1><p>Thank you for your attention</p>")
        ],
        onComplete: { _ in },
        onCancel: { }
    )
}
