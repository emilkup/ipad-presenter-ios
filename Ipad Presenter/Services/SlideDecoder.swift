import Foundation
import SwiftUI

struct SlideDecoder {
    // MARK: - Main decode methods

    static func decode(htmlContent: String) -> [Slide] {
        var slides: [Slide] = []

        // Clean up the HTML content first
        let cleanedContent = htmlContent.trimmingCharacters(in: .whitespacesAndNewlines)

        // Early validation
        guard !cleanedContent.isEmpty else {
            print("Warning: Empty HTML content provided")
            return [Slide(content: "<h1>Empty Content</h1><p>The provided HTML content was empty.</p>", notes: "")]
        }

        // Check for various slide separation methods

        // Method 1: <section> tags (reveal.js style)
        let sections = cleanedContent.components(separatedBy: "<section")

        if sections.count > 1 {
            // Process multiple sections
            for (index, section) in sections.enumerated() where index > 0 {
                let content = "<section" + section
                let notes = extractNotesFromHTML(content)
                let cleanSlideContent = cleanSlideContent(content)
                slides.append(Slide(content: cleanSlideContent, notes: notes))
            }
            print("Found \(slides.count) slides with <section> tags")
        } else {
            // Method 2: Check for <div class="slide"> or similar patterns
            let slidePatterns = [
                "<div class=\"slide\"",
                "<div class='slide'",
                "<article",
                "<!-- SLIDE",
                "<h1>", // Each h1 could be a new slide
                "<h2>" // Each h2 could be a new slide
            ]

            var foundSlides = false

            // Try each pattern
            for pattern in slidePatterns {
                let components = cleanedContent.components(separatedBy: pattern)
                if components.count > 1 {
                    foundSlides = true
                    for (index, component) in components.enumerated() where index > 0 {
                        let content = pattern + component
                        let notes = extractNotesFromHTML(content)
                        let cleanSlideContent = cleanSlideContent(content)

                        // Validate slide content
                        if !cleanSlideContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            slides.append(Slide(content: cleanSlideContent, notes: notes))
                        }
                    }
                    print("Found \(slides.count) slides with pattern: \(pattern)")
                    break
                }
            }

            // Method 3: If no patterns found, treat entire content as one slide
            if !foundSlides {
                let notes = extractNotesFromHTML(cleanedContent)
                let cleanSlideContent = cleanSlideContent(cleanedContent)
                slides.append(Slide(content: cleanSlideContent, notes: notes))
                print("Treating as single slide")
            }
        }

        // Ensure we always have at least one slide
        if slides.isEmpty {
            print("Warning: No slides could be created, generating fallback slide")
            slides.append(Slide(
                content: "<h1>Import Error</h1><p>Could not parse slides from the HTML content.</p><p>Please check that your file contains valid HTML.</p>",
                notes: "Fallback slide created due to parsing error"
            ))
        }

        // Validate each slide
        slides = slides.compactMap { slide in
            let trimmedContent = slide.content.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedContent.isEmpty else {
                print("Warning: Removing empty slide")
                return nil
            }
            return slide
        }

        print("Successfully created \(slides.count) slides")
        return slides
    }

    // Clean and optimize slide content for display while preserving original styles
    private static func cleanSlideContent(_ content: String) -> String {
        var cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)

        // Check if content already has a complete HTML structure
        let hasHtml = cleaned.lowercased().contains("<html")
        let hasHead = cleaned.lowercased().contains("<head")
        let hasBody = cleaned.lowercased().contains("<body")

        // If it's already a complete HTML document, preserve it but ensure viewport and basic styling
        if hasHtml && hasHead && hasBody {
            // Inject responsive viewport meta tag if missing
            if !cleaned.lowercased().contains("viewport") {
                let viewportMeta = """
                    <meta name="viewport" content="width=device-width, initial-scale=1.0">
                """
                if let headStart = cleaned.range(of: "<head>", options: .caseInsensitive) {
                    cleaned.insert(contentsOf: "\n    " + viewportMeta, at: headStart.upperBound)
                }
            }

            // Add minimal responsive styles if no existing styles
            if !cleaned.lowercased().contains("<style") && !cleaned.lowercased().contains("stylesheet") {
                let minimalStyles = """
                    <style>
                        img { max-width: 100%; height: auto; }
                        video { max-width: 100%; height: auto; }
                        table { max-width: 100%; }
                    </style>
                """
                if let headEnd = cleaned.range(of: "</head>", options: .caseInsensitive) {
                    cleaned.insert(contentsOf: minimalStyles + "\n    ", at: headEnd.lowerBound)
                }
            }

            return cleaned
        }

        // For partial HTML content, wrap it properly while preserving any existing styles
        let extractedStyles = extractExistingStyles(from: cleaned)
        let extractedScripts = extractExistingScripts(from: cleaned)
        let bodyContent = extractBodyContent(from: cleaned)

        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            \(extractedStyles)
            <style>
                /* Minimal fallback styles - only applied if no existing styles */
                body:not([class]):not([style]) {
                    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
                    margin: 0;
                    padding: 20px;
                    line-height: 1.6;
                }
                img { max-width: 100%; height: auto; }
                video { max-width: 100%; height: auto; }
                table { max-width: 100%; border-collapse: collapse; }
                .slide-content { width: 100%; }
            </style>
            \(extractedScripts)
        </head>
        <body>
            <div class="slide-content">
                \(bodyContent)
            </div>
        </body>
        </html>
        """
    }

    // Extract existing styles from HTML content
    private static func extractExistingStyles(from content: String) -> String {
        var styles = ""

        // Extract inline <style> tags
        let stylePattern = #"<style[^>]*>(.*?)</style>"#
        if let regex = try? NSRegularExpression(pattern: stylePattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) {
            let matches = regex.matches(in: content, options: [], range: NSRange(location: 0, length: content.utf16.count))
            for match in matches {
                if let range = Range(match.range, in: content) {
                    styles += String(content[range]) + "\n"
                }
            }
        }

        // Extract link tags for external stylesheets
        let linkPattern = #"<link[^>]*rel=['"]\s*stylesheet\s*['"'][^>]*>"#
        if let regex = try? NSRegularExpression(pattern: linkPattern, options: [.caseInsensitive]) {
            let matches = regex.matches(in: content, options: [], range: NSRange(location: 0, length: content.utf16.count))
            for match in matches {
                if let range = Range(match.range, in: content) {
                    styles += String(content[range]) + "\n"
                }
            }
        }

        return styles
    }

    // Extract existing scripts from HTML content
    private static func extractExistingScripts(from content: String) -> String {
        var scripts = ""

        // Extract <script> tags
        let scriptPattern = #"<script[^>]*>.*?</script>"#
        if let regex = try? NSRegularExpression(pattern: scriptPattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) {
            let matches = regex.matches(in: content, options: [], range: NSRange(location: 0, length: content.utf16.count))
            for match in matches {
                if let range = Range(match.range, in: content) {
                    scripts += String(content[range]) + "\n"
                }
            }
        }

        return scripts
    }

    static func decode(from url: URL) throws -> [Slide] {
        // Start accessing security scoped resource
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let htmlString = try String(contentsOf: url)
            print("HTML content loaded from: \(url.lastPathComponent)")

            var slides: [Slide] = []

            // First check if HTML has <section> tags for multiple slides
            let sections = htmlString.components(separatedBy: "<section>")

            if sections.count > 1 {
                // Process multiple sections (traditional reveal.js style)
                for (index, section) in sections.enumerated() where index > 0 {
                    let content = "<section>" + section
                    let notes = extractNotesFromHTML(content)
                    slides.append(Slide(content: content, notes: notes))
                }
                print("Found \(slides.count) slides with <section> tags")
            } else {
                // Single HTML file - use entire content as one slide
                let notes = extractNotesFromHTML(htmlString)
                slides.append(Slide(content: htmlString, notes: notes))
                print("Single HTML slide created from \(url.lastPathComponent)")
            }

            return slides
        } catch {
            Task { @MainActor in
                Logger.shared.error("Error decoding HTML file: \(error.localizedDescription)", category: "SlideDecoder")
            }
            throw AppError.slideDecoding("Failed to decode HTML file: \(error.localizedDescription)")
        }
    }

    // Load multiple HTML files as separate slides - each file becomes one slide
    static func decodeMultipleFiles(from urls: [URL]) throws -> [Slide] {
        var allSlides: [Slide] = []
        var errors: [String] = []

        for (_, url) in urls.enumerated() {
            // Start accessing security scoped resource
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let htmlString = try String(contentsOf: url)

                // Check if this HTML file contains multiple slides internally
                let internalSlides = decode(htmlContent: htmlString)

                if internalSlides.count > 1 {
                    // If the file has multiple slides, add them all with file context
                    for (slideIndex, slide) in internalSlides.enumerated() {
                        let enhancedNotes = slide.notes.isEmpty ?
                            "Slide \(slideIndex + 1) from file: \(url.lastPathComponent)" :
                            "\(slide.notes)\n\n[From file: \(url.lastPathComponent), Slide \(slideIndex + 1)]"

                        let enhancedSlide = Slide(content: slide.content, notes: enhancedNotes)
                        allSlides.append(enhancedSlide)
                    }
                    Task { @MainActor in
                        Logger.shared.debug("Loaded \(internalSlides.count) slides from \(url.lastPathComponent)", category: "SlideDecoder")
                    }
                } else {
                    // Single slide file - treat entire file as one slide
                    let notes = extractNotesFromHTML(htmlString)
                    let enhancedNotes = notes.isEmpty ?
                        "From file: \(url.lastPathComponent)" :
                        "\(notes)\n\n[From file: \(url.lastPathComponent)]"

                    let slide = Slide(content: cleanSlideContent(htmlString), notes: enhancedNotes)
                    allSlides.append(slide)
                    Task { @MainActor in
                        Logger.shared.debug("Loaded single slide from \(url.lastPathComponent)", category: "SlideDecoder")
                    }
                }
            } catch {
                let errorMsg = "Error loading file \(url.lastPathComponent): \(error.localizedDescription)"
                Task { @MainActor in
                    Logger.shared.warning(errorMsg, category: "SlideDecoder")
                }
                errors.append(errorMsg)
            }
        }

        if allSlides.isEmpty && !errors.isEmpty {
            throw AppError.slideDecoding("Failed to load any slides. Errors: \(errors.joined(separator: ", "))")
        }

        let slideCount = allSlides.count
        Task { @MainActor in
            Logger.shared.info("Total slides loaded from multiple files: \(slideCount)", category: "SlideDecoder")
        }
        return allSlides
    }

    // NEW: Combine multiple HTML files into a single unified presentation
    static func combineMultipleFiles(from urls: [URL]) throws -> [Slide] {
        var combinedContent = """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=device-width, initial-scale=1.0">
            <title>Combined Presentation</title>
            <style>
                body {
                    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
                    margin: 0;
                    padding: 40px;
                    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                    color: white;
                    line-height: 1.6;
                    min-height: 100vh;
                }
                .file-section {
                    background: rgba(255, 255, 255, 0.1);
                    backdrop-filter: blur(10px);
                    border-radius: 20px;
                    padding: 30px;
                    margin: 30px 0;
                    border: 1px solid rgba(255, 255, 255, 0.2);
                }
                .file-header {
                    background: rgba(255, 255, 255, 0.2);
                    padding: 15px 25px;
                    border-radius: 15px;
                    margin-bottom: 25px;
                    font-weight: bold;
                    font-size: 1.2em;
                    text-align: center;
                }
                .file-content {
                    background: rgba(255, 255, 255, 0.95);
                    color: #333;
                    padding: 25px;
                    border-radius: 15px;
                    box-shadow: 0 8px 32px rgba(0, 0, 0, 0.1);
                }
                h1, h2, h3 {
                    margin-top: 0;
                    color: #2c3e50;
                }
                p { margin-bottom: 1em; }
                img { max-width: 100%; height: auto; border-radius: 8px; }
                code {
                    background: #f8f9fa;
                    padding: 2px 6px;
                    border-radius: 4px;
                    font-family: 'SF Mono', Monaco, monospace;
                }
                pre {
                    background: #f8f9fa;
                    padding: 15px;
                    border-radius: 8px;
                    overflow-x: auto;
                }
            </style>
        </head>
        <body>
        """

        var allNotes: [String] = []
        var errors: [String] = []

        for (index, url) in urls.enumerated() {
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            do {
                let htmlString = try String(contentsOf: url)
                let fileName = url.lastPathComponent

                // Extract body content or use full content
                let bodyContent = extractBodyContent(from: htmlString)
                let notes = extractNotesFromHTML(htmlString)

                combinedContent += """

                <div class="file-section">
                    <div class="file-header">
                        📄 \(fileName) (File \(index + 1) of \(urls.count))
                    </div>
                    <div class="file-content">
                        \(bodyContent)
                    </div>
                </div>
                """

                if !notes.isEmpty {
                    allNotes.append("**\(fileName):**\n\(notes)")
                }

                Task { @MainActor in
                    Logger.shared.debug("Combined content from \(fileName)", category: "SlideDecoder")
                }
            } catch {
                let errorMsg = "Error reading file \(url.lastPathComponent): \(error.localizedDescription)"
                errors.append(errorMsg)
                Task { @MainActor in
                    Logger.shared.warning(errorMsg, category: "SlideDecoder")
                }
            }
        }

        combinedContent += """

        </body>
        </html>
        """

        if !errors.isEmpty {
            let errorSection = """
            <div class="file-section" style="border-color: #ff6b6b;">
                <div class="file-header" style="background: rgba(255, 107, 107, 0.3);">
                    ⚠️ Errors Encountered
                </div>
                <div class="file-content">
                    <ul>
                        \(errors.map { "<li>\($0)</li>" }.joined())
                    </ul>
                </div>
            </div>
            """
            combinedContent = combinedContent.replacingOccurrences(of: "</body>", with: errorSection + "\n</body>")
        }

        let combinedNotes = allNotes.isEmpty ?
            "Combined presentation from \(urls.count) HTML files" :
            "Combined presentation from \(urls.count) HTML files:\n\n" + allNotes.joined(separator: "\n\n")

        let slide = Slide(content: combinedContent, notes: combinedNotes)

        Task { @MainActor in
            Logger.shared.info("Successfully combined \(urls.count) HTML files into single presentation", category: "SlideDecoder")
        }

        return [slide]
    }

    // Helper to extract body content from HTML while preserving structure
    private static func extractBodyContent(from html: String) -> String {
        var content = html.trimmingCharacters(in: .whitespacesAndNewlines)

        // Try to extract content between <body> tags
        if let bodyStart = content.range(of: "<body", options: .caseInsensitive),
           let bodyContentStart = content[bodyStart.lowerBound...].range(of: ">"),
           let bodyEnd = content.range(of: "</body>", options: .caseInsensitive) {
            let bodyContent = String(content[bodyContentStart.upperBound..<bodyEnd.lowerBound])
            return bodyContent.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // If no body tags, try to extract content after <head>
        if let headEnd = content.range(of: "</head>", options: .caseInsensitive) {
            let afterHead = String(content[headEnd.upperBound...])
            return afterHead
                .replacingOccurrences(of: "<html[^>]*>", with: "", options: .regularExpression)
                .replacingOccurrences(of: "</html>", with: "", options: .caseInsensitive)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Remove HTML declaration and html tags but preserve everything else
        content = content
            .replacingOccurrences(of: #"<!DOCTYPE[^>]*>"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"<html[^>]*>"#, with: "", options: [.regularExpression, .caseInsensitive])
            .replacingOccurrences(of: "</html>", with: "", options: .caseInsensitive)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        // If content looks like a complete head section, try to extract just the visible content
        if content.lowercased().contains("<head>") {
            if let headStart = content.range(of: "<head>", options: .caseInsensitive),
               let headEnd = content.range(of: "</head>", options: .caseInsensitive) {
                let beforeHead = String(content[..<headStart.lowerBound])
                let afterHead = String(content[headEnd.upperBound...])
                content = (beforeHead + afterHead).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        return content
    }

    // MARK: - Notes Extraction from HTML

    /// Extrahiert Notizen aus HTML in verschiedenen Formaten:
    /// 1. HTML Kommentare: <!-- NOTES: Deine Notizen hier -->
    /// 2. Data Attribute: <div data-notes="Deine Notizen hier">
    /// 3. Verstecktes Element: <div class="speaker-notes" style="display:none">Notizen</div>
    /// 4. Meta Tag: <meta name="slide-notes" content="Deine Notizen">
    private static func extractNotesFromHTML(_ html: String) -> String {
        var extractedNotes: [String] = []

        // 1. HTML Kommentare mit NOTES: oder NOTE:
        do {
            let commentRegex = try NSRegularExpression(pattern: "<!--\\s*(NOTES?|SPEAKER-NOTES?):\\s*(.*?)\\s*-->", options: [.caseInsensitive, .dotMatchesLineSeparators])
            let matches = commentRegex.matches(in: html, options: [], range: NSRange(location: 0, length: html.utf16.count))
            for match in matches {
                if match.numberOfRanges > 2 {
                    let noteRange = match.range(at: 2)
                    if let swiftRange = Range(noteRange, in: html) {
                        let noteText = String(html[swiftRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                        if !noteText.isEmpty {
                            extractedNotes.append(noteText)
                        }
                    }
                }
            }
        } catch {
            print("Error parsing comment regex: \(error)")
        }

        // 2. Data Attribute data-notes
        do {
            let dataNotesRegex = try NSRegularExpression(pattern: "data-notes\\s*=\\s*[\"'](.*?)[\"']", options: [.caseInsensitive, .dotMatchesLineSeparators])
            let matches = dataNotesRegex.matches(in: html, options: [], range: NSRange(location: 0, length: html.utf16.count))
            for match in matches {
                if match.numberOfRanges > 1 {
                    let noteRange = match.range(at: 1)
                    if let swiftRange = Range(noteRange, in: html) {
                        let noteText = String(html[swiftRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                        if !noteText.isEmpty {
                            extractedNotes.append(noteText)
                        }
                    }
                }
            }
        } catch {
            print("Error parsing data-notes regex: \(error)")
        }

        // 3. Verstecktes Element mit class="speaker-notes" oder class="notes"
        do {
            let hiddenNotesRegex = try NSRegularExpression(pattern: "<[^>]*class\\s*=\\s*[\"'][^\"']*(?:speaker-notes|notes)[^\"']*[\"'][^>]*>(.*?)</[^>]+>", options: [.caseInsensitive, .dotMatchesLineSeparators])
            let matches = hiddenNotesRegex.matches(in: html, options: [], range: NSRange(location: 0, length: html.utf16.count))
            for match in matches {
                if match.numberOfRanges > 1 {
                    let noteRange = match.range(at: 1)
                    if let swiftRange = Range(noteRange, in: html) {
                        let noteText = String(html[swiftRange])
                            .replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression) // Remove HTML tags
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        if !noteText.isEmpty {
                            extractedNotes.append(noteText)
                        }
                    }
                }
            }
        } catch {
            print("Error parsing hidden notes regex: \(error)")
        }

        // 4. Meta Tag für Slide-Notizen
        do {
            let metaRegex = try NSRegularExpression(pattern: "<meta\\s+name\\s*=\\s*[\"']slide-notes[\"']\\s+content\\s*=\\s*[\"'](.*?)[\"']", options: [.caseInsensitive, .dotMatchesLineSeparators])
            let matches = metaRegex.matches(in: html, options: [], range: NSRange(location: 0, length: html.utf16.count))
            for match in matches {
                if match.numberOfRanges > 1 {
                    let noteRange = match.range(at: 1)
                    if let swiftRange = Range(noteRange, in: html) {
                        let noteText = String(html[swiftRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                        if !noteText.isEmpty {
                            extractedNotes.append(noteText)
                        }
                    }
                }
            }
        } catch {
            print("Error parsing meta notes regex: \(error)")
        }

        // Kombiniere alle gefundenen Notizen
        let combinedNotes = extractedNotes.joined(separator: "\n\n")

        if !combinedNotes.isEmpty {
            print("📝 Notizen gefunden: \(combinedNotes.prefix(50))...")
        }

        return combinedNotes
    }
}
