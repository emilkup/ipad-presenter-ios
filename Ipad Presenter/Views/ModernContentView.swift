import SwiftUI
import Foundation
import UniformTypeIdentifiers

struct ModernContentView: View {
    @EnvironmentObject private var state: PresentationState
    @EnvironmentObject var externalDisplayManager: ExternalDisplayManager
    @State private var presentations: [Presentation] = []
    @State private var isImporterPresented = false
    @State private var isMultipleImporterPresented = false
    @State private var searchText = ""
    @State private var selectedSortOption: SortOption = .dateModified
    @State private var showDeleteAlert = false
    @State private var deleteIndexSet: IndexSet? = nil
    @State private var showUndo = false
    @State private var showImportError = false
    @State private var importErrorMessage = ""
    @State private var showRenameAlert = false
    @State private var renameIndex: Int? = nil
    @State private var renameText: String = ""
    @State private var lastDeletedPresentation: Presentation? = nil
    @State private var lastDeletedIndex: Int? = nil
    @State private var showNotesExportSheet = false
    @State private var notesExportText = ""
    @State private var showMultipleFilesImport = false
    @State private var pendingImportedFiles: [ImportedFile]? = nil
    @State private var showSettings = false
    @State private var showStatistics = false
    @State private var viewMode: ViewMode = .grid
    @State private var selectedFilterCategory: FilterCategory = .all
    @Environment(\.scenePhase) private var scenePhase

    enum SortOption: String, CaseIterable {
        case name = "Name"
        case dateModified = "Date Modified"
        case dateCreated = "Date Created"
        case slideCount = "Slide Count"

        var systemImage: String {
            switch self {
            case .name: return "textformat.abc"
            case .dateModified: return "clock.arrow.circlepath"
            case .dateCreated: return "calendar.badge.plus"
            case .slideCount: return "doc.text"
            }
        }
    }

    enum ViewMode: String, CaseIterable {
        case grid = "Grid"
        case list = "List"
        case compact = "Compact"

        var systemImage: String {
            switch self {
            case .grid: return "square.grid.2x2"
            case .list: return "list.bullet"
            case .compact: return "list.dash"
            }
        }
    }

    enum FilterCategory: String, CaseIterable {
        case all = "All"
        case recent = "Recent"
        case favorites = "Favorites"
        case large = "Large"
        case small = "Small"

        var systemImage: String {
            switch self {
            case .all: return "doc.on.doc"
            case .recent: return "clock"
            case .favorites: return "heart"
            case .large: return "doc.text"
            case .small: return "doc"
            }
        }
    }

    var filteredAndSortedPresentations: [Presentation] {
        var filtered = presentations

        // Apply search filter
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.fileName.localizedCaseInsensitiveContains(searchText) }
        }

        // Apply category filter
        switch selectedFilterCategory {
        case .all:
            break
        case .recent:
            // Show presentations modified in last 7 days
            let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            filtered = filtered.filter { $0.modifiedDate >= sevenDaysAgo }
        case .favorites:
            filtered = filtered.filter { $0.isFavorite }
        case .large:
            filtered = filtered.filter { $0.slides.count > 10 }
        case .small:
            filtered = filtered.filter { $0.slides.count <= 10 }
        }

        // Apply sorting
        switch selectedSortOption {
        case .name:
            filtered.sort { $0.fileName.localizedCaseInsensitiveCompare($1.fileName) == .orderedAscending }
        case .dateModified:
            filtered.sort { $0.modifiedDate > $1.modifiedDate }
        case .dateCreated:
            filtered.sort { $0.createdDate > $1.createdDate }
        case .slideCount:
            filtered.sort { $0.slides.count > $1.slides.count }
        }

        return filtered
    }

    var body: some View {
        if state.isPresenting {
            // Show presentation view when presenting
            UltimatePresentationView {
                // Save function when presentation ends
                PersistenceService.shared.savePresentations(presentations)
            }
            .environmentObject(state)
            .environmentObject(externalDisplayManager)
        } else {
            // Show main content view (presentation list)
            mainContentView
        }
    }

    private var mainContentView: some View {
        NavigationView {
            ZStack {
                // Modern gradient background
                LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color(.systemBackground).opacity(0.8),
                        Color(.systemBlue).opacity(0.05)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Modern Header
                    modernHeader

                    // Filter and Sort Bar
                    filterSortBar

                    // Main Content
                    if presentations.isEmpty {
                        modernEmptyState
                    } else if filteredAndSortedPresentations.isEmpty {
                        noSearchResultsView
                    } else {
                        presentationsContent
                    }
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                loadPresentations()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    loadPresentations()
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $isImporterPresented) {
            DocumentPicker(
                allowedContentTypes: [.html],
                allowsMultipleSelection: false
            ) { urls in
                importPresentations(from: urls)
            }
        }
        .sheet(isPresented: $isMultipleImporterPresented) {
            DocumentPicker(
                allowedContentTypes: [.html],
                allowsMultipleSelection: true
            ) { urls in
                importMultipleFilesWithOrdering(from: urls)
            }
        }
        .sheet(isPresented: $showMultipleFilesImport) {
            if let importedFiles = pendingImportedFiles {
                MultipleFilesOrderingView(
                    importedFiles: importedFiles,
                    onComplete: { presentation in
                        presentations.append(presentation)
                        PersistenceService.shared.savePresentations(presentations)
                        showMultipleFilesImport = false
                        pendingImportedFiles = nil
                    },
                    onCancel: {
                        showMultipleFilesImport = false
                        pendingImportedFiles = nil
                    }
                )
            }
        }
        .sheet(isPresented: $showSettings) {
            PresentationSettingsView()
        }
        .sheet(isPresented: $showStatistics) {
            StatisticsView(presentations: presentations)
        }
        .sheet(isPresented: $showNotesExportSheet) {
            NotesExportSheet(notesText: notesExportText)
        }
        .alert("Delete Presentation", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                if let indexSet = deleteIndexSet {
                    deletePresentations(at: indexSet)
                }
            }
        } message: {
            Text("This action cannot be undone.")
        }
        .alert("Import Error", isPresented: $showImportError) {
            Button("OK") { }
        } message: {
            Text(importErrorMessage)
        }
        .overlay(alignment: .bottom) {
            if showUndo, let lastDeleted = lastDeletedPresentation {
                undoDeleteView(presentation: lastDeleted)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .savePresentation)) { _ in
            PersistenceService.shared.savePresentations(presentations)
        }
    }

    // MARK: - Modern Header
    private var modernHeader: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Presentations")
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    Text("\(presentations.count) presentation\(presentations.count == 1 ? "" : "s")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                HStack(spacing: 12) {
                    // Statistics Button
                    Button(action: { showStatistics = true }) {
                        Image(systemName: "chart.bar.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                            .frame(width: 44, height: 44)
                            .background(.blue.opacity(0.1))
                            .clipShape(Circle())
                    }

                    // Settings Button
                    Button(action: { showSettings = true }) {
                        Image(systemName: "gearshape.fill")
                            .font(.title2)
                            .foregroundColor(.gray)
                            .frame(width: 44, height: 44)
                            .background(.gray.opacity(0.1))
                            .clipShape(Circle())
                    }

                    // Import Menu
                    Menu {
                        Button(action: { isImporterPresented = true }) {
                            Label("Import Single File", systemImage: "doc.badge.plus")
                        }

                        Button(action: { isMultipleImporterPresented = true }) {
                            Label("Import Multiple Files", systemImage: "doc.on.doc")
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(.blue)
                            .clipShape(Circle())
                    }
                }
            }

            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Search presentations...", text: $searchText)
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
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - Filter and Sort Bar
    private var filterSortBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // Category Filter
                ForEach(FilterCategory.allCases, id: \.self) { category in
                    Button(action: { selectedFilterCategory = category }) {
                        HStack(spacing: 6) {
                            Image(systemName: category.systemImage)
                                .font(.caption)
                            Text(category.rawValue)
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(selectedFilterCategory == category ? .blue : .gray.opacity(0.2))
                        .foregroundColor(selectedFilterCategory == category ? .white : .primary)
                        .clipShape(Capsule())
                    }
                }

                Divider()
                    .frame(height: 20)

                // View Mode
                ForEach(ViewMode.allCases, id: \.self) { mode in
                    Button(action: { viewMode = mode }) {
                        Image(systemName: mode.systemImage)
                            .font(.caption)
                            .padding(8)
                            .background(viewMode == mode ? .blue : .gray.opacity(0.2))
                            .foregroundColor(viewMode == mode ? .white : .primary)
                            .clipShape(Circle())
                    }
                }

                Divider()
                    .frame(height: 20)

                // Sort Options
                Menu {
                    ForEach(SortOption.allCases, id: \.self) { option in
                        Button(action: { selectedSortOption = option }) {
                            Label(option.rawValue, systemImage: option.systemImage)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: selectedSortOption.systemImage)
                            .font(.caption)
                        Text("Sort")
                            .font(.caption)
                            .fontWeight(.medium)
                        Image(systemName: "chevron.down")
                            .font(.caption2)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.gray.opacity(0.2))
                    .foregroundColor(.primary)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.vertical, 8)
    }

    // MARK: - Presentations Content
    private var presentationsContent: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                switch viewMode {
                case .grid:
                    gridView
                case .list:
                    listView
                case .compact:
                    compactView
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 100)
        }
    }

    private var gridView: some View {
        LazyVGrid(columns: [
            GridItem(.adaptive(minimum: 300), spacing: 16)
        ], spacing: 16) {
            ForEach(Array(filteredAndSortedPresentations.enumerated()), id: \.element.id) { index, presentation in
                ModernPresentationCard(
                    presentation: presentation,
                    isActive: state.activePresentation?.id == presentation.id,
                    onTap: { startPresentation(presentation) },
                    onRename: { renamePresentation(at: index) },
                    onDelete: { deletePresentation(at: index) },
                    onDuplicate: { duplicatePresentation(presentation) },
                    onExportNotes: { exportNotes(from: presentation) }
                )
            }
        }
    }

    private var listView: some View {
        LazyVStack(spacing: 8) {
            ForEach(Array(filteredAndSortedPresentations.enumerated()), id: \.element.id) { index, presentation in
                ModernPresentationListItem(
                    presentation: presentation,
                    isActive: state.activePresentation?.id == presentation.id,
                    onTap: { startPresentation(presentation) },
                    onRename: { renamePresentation(at: index) },
                    onDelete: { deletePresentation(at: index) },
                    onDuplicate: { duplicatePresentation(presentation) },
                    onExportNotes: { exportNotes(from: presentation) }
                )
            }
        }
    }

    private var compactView: some View {
        LazyVStack(spacing: 4) {
            ForEach(Array(filteredAndSortedPresentations.enumerated()), id: \.element.id) { index, presentation in
                CompactPresentationRow(
                    presentation: presentation,
                    isActive: state.activePresentation?.id == presentation.id,
                    onTap: { startPresentation(presentation) },
                    onRename: { renamePresentation(at: index) },
                    onDelete: { deletePresentation(at: index) }
                )
            }
        }
    }

    // MARK: - Empty States
    private var modernEmptyState: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 24) {
                // Animated Icon
                ZStack {
                    Circle()
                        .fill(.blue.opacity(0.1))
                        .frame(width: 120, height: 120)

                    Image(systemName: "doc.badge.plus")
                        .font(.system(size: 48, weight: .light))
                        .foregroundColor(.blue)
                }

                VStack(spacing: 12) {
                    Text("No presentations yet")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text("Import HTML slides or open the three-slide example.")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }

                VStack(spacing: 12) {
                    Button(action: { isImporterPresented = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.badge.plus")
                            Text("Import Presentation")
                                .fontWeight(.semibold)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 16)
                        .background(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button(action: { isMultipleImporterPresented = true }) {
                        HStack(spacing: 8) {
                            Image(systemName: "doc.on.doc")
                            Text("Import Multiple Files")
                        }
                        .foregroundColor(.blue)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button("Open Example") {
                        guard let url = Bundle.main.url(forResource: "Orbit", withExtension: "html") else {
                            importErrorMessage = "The example presentation is missing."
                            showImportError = true
                            return
                        }
                        importPresentations(from: [url])
                        if let example = presentations.last {
                            startPresentation(example)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var noSearchResultsView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "magnifyingglass")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(.secondary)

            VStack(spacing: 8) {
                Text("No Results")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("No presentations found for '\(searchText)'")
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

    // MARK: - Undo Delete View
    private func undoDeleteView(presentation: Presentation) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Deleted \(presentation.fileName)")
                    .font(.headline)
                    .foregroundColor(.white)

                Text("Tap to undo")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
            }

            Spacer()

            Button(action: undoDelete) {
                Text("Undo")
                    .font(.headline)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.white)
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(.black.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                withAnimation {
                    showUndo = false
                    lastDeletedPresentation = nil
                    lastDeletedIndex = nil
                }
            }
        }
    }

    // MARK: - Helper Functions
    private func loadPresentations() {
        presentations = PersistenceService.shared.loadPresentations()
    }

    private func startPresentation(_ presentation: Presentation) {
        // Start the presentation using PresentationState
        state.start(presentation: presentation)
    }

    private func renamePresentation(at index: Int) {
        renameIndex = index
        renameText = presentations[index].fileName
        showRenameAlert = true
    }

    private func deletePresentation(at index: Int) {
        deleteIndexSet = IndexSet([index])
        showDeleteAlert = true
    }

    private func deletePresentations(at indexSet: IndexSet) {
        guard let index = indexSet.first else { return }

        lastDeletedPresentation = presentations[index]
        lastDeletedIndex = index

        presentations.remove(atOffsets: indexSet)
        PersistenceService.shared.savePresentations(presentations)

        withAnimation {
            showUndo = true
        }
    }

    private func undoDelete() {
        guard let presentation = lastDeletedPresentation,
              let index = lastDeletedIndex else { return }

        presentations.insert(presentation, at: min(index, presentations.count))
        PersistenceService.shared.savePresentations(presentations)

        withAnimation {
            showUndo = false
            lastDeletedPresentation = nil
            lastDeletedIndex = nil
        }
    }

    private func duplicatePresentation(_ presentation: Presentation) {
        var newPresentation = presentation
        newPresentation = Presentation(
            fileName: "\(presentation.fileName) Copy",
            slides: presentation.slides
        )
        presentations.append(newPresentation)
        PersistenceService.shared.savePresentations(presentations)
    }

    private func exportNotes(from presentation: Presentation) {
        let notesText = presentation.slides.enumerated().compactMap { index, slide in
            slide.notes.isEmpty ? nil : "Slide \(index + 1):\n\(slide.notes)"
        }.joined(separator: "\n\n")

        notesExportText = notesText
        showNotesExportSheet = true
    }

    private func importPresentations(from urls: [URL]) {
        for url in urls {
            // Start accessing security scoped resource
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let content = try String(contentsOf: url)
                print("Imported file: \(url.lastPathComponent) (\(content.count) characters)")

                let slides = SlideDecoder.decode(htmlContent: content)

                if slides.isEmpty {
                    importErrorMessage = "No slides found in \(url.lastPathComponent). Please check that the file contains valid HTML content."
                    showImportError = true
                    continue
                }

                let presentation = Presentation(
                    fileName: url.deletingPathExtension().lastPathComponent,
                    slides: slides
                )

                presentations.append(presentation)
                print("Created presentation: \(presentation.fileName) with \(slides.count) slides")
            } catch {
                importErrorMessage = "Failed to import \(url.lastPathComponent): \(error.localizedDescription)"
                showImportError = true
                print("Import error: \(importErrorMessage)")
            }
        }

        PersistenceService.shared.savePresentations(presentations)
    }

    private func importMultipleFilesWithOrdering(from urls: [URL]) {
        var importedFiles: [ImportedFile] = []
        var errors: [String] = []

        for url in urls {
            // Start accessing security scoped resource
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let content = try String(contentsOf: url)
                let importedFile = ImportedFile(
                    name: url.lastPathComponent,
                    content: content
                )
                importedFiles.append(importedFile)
                print("Successfully imported: \(url.lastPathComponent) (\(content.count) characters)")
            } catch {
                let errorMsg = "Failed to import \(url.lastPathComponent): \(error.localizedDescription)"
                errors.append(errorMsg)
                print("Import error: \(errorMsg)")
            }
        }

        if importedFiles.isEmpty {
            importErrorMessage = "Failed to import any files: \(errors.joined(separator: ", "))"
            showImportError = true
            print("No files imported successfully")
            return
        }

        if !errors.isEmpty {
            print("Some files failed to import: \(errors.joined(separator: ", "))")
        }

        print("Showing multiple files import view with \(importedFiles.count) files")

        // Show the ordering view
        pendingImportedFiles = importedFiles
        showMultipleFilesImport = true
    }
}

// MARK: - Notes Export Sheet
struct NotesExportSheet: View {
    let notesText: String
    @Environment(\.dismiss) private var dismiss
    @State private var showShareSheet = false

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if notesText.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "note.text")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)

                        Text("No Notes Found")
                            .font(.title2)
                            .fontWeight(.semibold)

                        Text("This presentation doesn't have any notes to export.")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Preview")
                                .font(.headline)
                                .padding(.horizontal)

                            Text(notesText)
                                .font(.body)
                                .padding()
                                .background(.regularMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(.horizontal)
                        }
                    }

                    Button(action: { showShareSheet = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "square.and.arrow.up")
                            Text("Share Notes")
                                .fontWeight(.semibold)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(.horizontal)
                    .padding(.bottom)
                }
            }
            .navigationTitle("Export Notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [notesText])
        }
    }
}

// MARK: - Share Sheet
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // No updates needed
    }
}

#Preview {
    ModernContentView()
        .environmentObject(PresentationState())
        .environmentObject(ExternalDisplayManager(presentationState: PresentationState()))
}
