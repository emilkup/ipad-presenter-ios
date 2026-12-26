import SwiftUI
import WebKit
import UniformTypeIdentifiers

struct EnhancedSlideView: UIViewRepresentable {
    let htmlContent: String
    let isPreview: Bool
    let isExternalDisplay: Bool
    let availableSize: CGSize
    let backgroundColor: Color
    let allowsZoom: Bool
    let allowsScrolling: Bool

    init(
        htmlContent: String,
        isPreview: Bool = false,
        isExternalDisplay: Bool = false,
        availableSize: CGSize = CGSize(width: 800, height: 600),
        backgroundColor: Color = .white,
        allowsZoom: Bool = false,
        allowsScrolling: Bool = false
    ) {
        self.htmlContent = htmlContent
        self.isPreview = isPreview
        self.isExternalDisplay = isExternalDisplay
        self.availableSize = availableSize
        self.backgroundColor = backgroundColor
        self.allowsZoom = allowsZoom
        self.allowsScrolling = allowsScrolling
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.scrollView.delegate = context.coordinator

        // Configure webview settings
        webView.isOpaque = false
        webView.backgroundColor = UIColor(backgroundColor)
        webView.scrollView.backgroundColor = UIColor(backgroundColor)

        // Zoom and scroll settings
        webView.scrollView.isScrollEnabled = allowsScrolling
        webView.scrollView.showsVerticalScrollIndicator = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.scrollView.bounces = false

        if allowsZoom {
            webView.scrollView.minimumZoomScale = 0.5
            webView.scrollView.maximumZoomScale = 3.0
            webView.scrollView.zoomScale = 1.0
        } else {
            webView.scrollView.minimumZoomScale = 1.0
            webView.scrollView.maximumZoomScale = 1.0
        }

        // Load content
        loadContent(in: webView)

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // Update content if needed
        loadContent(in: webView)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    private func loadContent(in webView: WKWebView) {
        let wrappedHTML = createWrappedHTML()
        webView.loadHTMLString(wrappedHTML, baseURL: nil)
    }

    private func createWrappedHTML() -> String {
        let scaleFactor = isPreview ? 0.3 : 1.0
        let viewportWidth = Int(availableSize.width / scaleFactor)
        let viewportHeight = Int(availableSize.height / scaleFactor)

        let backgroundColorHex = backgroundColor.toHex()

        // Check if content already has viewport and styles
        let hasViewport = htmlContent.lowercased().contains("viewport")
        let _ = htmlContent.lowercased().contains("<style") || htmlContent.lowercased().contains("stylesheet")
        let isCompleteHTML = htmlContent.lowercased().contains("<html") && htmlContent.lowercased().contains("<head") && htmlContent.lowercased().contains("<body")

        // If it's already complete HTML, return it mostly unchanged to preserve existing styling
        if isCompleteHTML {
            var modifiedContent = htmlContent

            // Only add viewport if completely missing
            if !hasViewport {
                let newViewport = "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0, maximum-scale=\(allowsZoom ? 3.0 : 1.0), user-scalable=\(allowsZoom ? "yes" : "no")\">"
                if let headStart = modifiedContent.range(of: "<head>", options: .caseInsensitive) {
                    modifiedContent.insert(contentsOf: "\n    " + newViewport, at: headStart.upperBound)
                }
            }

            // Add only essential touch handling for iPad
            let touchStyles = """
            <style>
                /* iPad Presenter touch handling only */
                * {
                    -webkit-touch-callout: none;
                    -webkit-user-select: \(isPreview ? "none" : "text");
                }
            </style>
            """

            if let headEnd = modifiedContent.range(of: "</head>", options: .caseInsensitive) {
                modifiedContent.insert(contentsOf: touchStyles + "\n    ", at: headEnd.lowerBound)
            }

            return modifiedContent
        }

        // For partial HTML or HTML without styles, provide our enhanced wrapper
        return """
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="UTF-8">
            <meta name="viewport" content="width=\(viewportWidth), height=\(viewportHeight), initial-scale=\(scaleFactor), maximum-scale=\(allowsZoom ? 3.0 : scaleFactor), user-scalable=\(allowsZoom ? "yes" : "no")">
            <style>
                * {
                    box-sizing: border-box;
                    margin: 0;
                    padding: 0;
                }

                html, body {
                    width: 100%;
                    height: 100vh;
                    background-color: \(backgroundColorHex);
                    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;
                    overflow: \(allowsScrolling ? "auto" : "hidden");
                    -webkit-text-size-adjust: none;
                    -webkit-touch-callout: none;
                    -webkit-user-select: \(isPreview ? "none" : "text");
                }

                .slide-container {
                    width: 100%;
                    height: 100vh;
                    display: flex;
                    flex-direction: column;
                    justify-content: center;
                    align-items: center;
                    padding: 20px;
                    position: relative;
                }

                .slide-content {
                    width: 100%;
                    max-width: 100%;
                    height: auto;
                    max-height: 100%;
                    display: flex;
                    flex-direction: column;
                    justify-content: center;
                    align-items: center;
                    text-align: center;
                }

                /* Responsive typography - only applied to elements without existing styles */
                h1:not([style]) {
                    font-size: clamp(2rem, 5vw, 4rem);
                    font-weight: 700;
                    margin-bottom: 1rem;
                    line-height: 1.2;
                }

                h2:not([style]) {
                    font-size: clamp(1.5rem, 4vw, 3rem);
                    font-weight: 600;
                    margin-bottom: 0.8rem;
                    line-height: 1.3;
                }

                h3:not([style]) {
                    font-size: clamp(1.2rem, 3vw, 2rem);
                    font-weight: 500;
                    margin-bottom: 0.6rem;
                    line-height: 1.4;
                }

                p:not([style]) {
                    font-size: clamp(1rem, 2.5vw, 1.5rem);
                    line-height: 1.6;
                    margin-bottom: 1rem;
                    max-width: 80%;
                }

                ul:not([style]), ol:not([style]) {
                    font-size: clamp(0.9rem, 2vw, 1.3rem);
                    line-height: 1.6;
                    text-align: left;
                    max-width: 80%;
                }

                li:not([style]) {
                    margin-bottom: 0.5rem;
                }

                img:not([style]) {
                    max-width: 90%;
                    max-height: 60vh;
                    height: auto;
                    object-fit: contain;
                    border-radius: 8px;
                    margin: 1rem 0;
                }

                video:not([style]) {
                    max-width: 90%;
                    max-height: 60vh;
                    height: auto;
                    border-radius: 8px;
                    margin: 1rem 0;
                }

                table:not([style]) {
                    width: 100%;
                    max-width: 90%;
                    border-collapse: collapse;
                    margin: 1rem 0;
                    font-size: clamp(0.8rem, 1.5vw, 1.2rem);
                }

                th:not([style]), td:not([style]) {
                    padding: 0.5rem;
                    border: 1px solid #ddd;
                    text-align: left;
                }

                th:not([style]) {
                    background-color: #f5f5f5;
                    font-weight: 600;
                }

                code:not([style]) {
                    background-color: #f5f5f5;
                    padding: 0.2rem 0.4rem;
                    border-radius: 4px;
                    font-family: 'SF Mono', Monaco, 'Cascadia Code', 'Roboto Mono', Consolas, 'Courier New', monospace;
                    font-size: 0.9em;
                }

                pre:not([style]) {
                    background-color: #f5f5f5;
                    padding: 1rem;
                    border-radius: 8px;
                    overflow-x: auto;
                    margin: 1rem 0;
                    max-width: 90%;
                }

                pre code {
                    background: none;
                    padding: 0;
                }

                blockquote:not([style]) {
                    border-left: 4px solid #007AFF;
                    padding-left: 1rem;
                    margin: 1rem 0;
                    font-style: italic;
                    color: #666;
                }

                /* Animation support */
                .fade-in {
                    animation: fadeIn 0.5s ease-in;
                }

                .slide-in {
                    animation: slideIn 0.5s ease-out;
                }

                @keyframes fadeIn {
                    from { opacity: 0; }
                    to { opacity: 1; }
                }

                @keyframes slideIn {
                    from { transform: translateX(-20px); opacity: 0; }
                    to { transform: translateX(0); opacity: 1; }
                }

                /* Dark mode support */
                @media (prefers-color-scheme: dark) {
                    html, body {
                        background-color: #1c1c1e;
                        color: #ffffff;
                    }

                    th:not([style]) {
                        background-color: #2c2c2e;
                    }

                    th:not([style]), td:not([style]) {
                        border-color: #3a3a3c;
                    }

                    code:not([style]), pre:not([style]) {
                        background-color: #2c2c2e;
                        color: #ffffff;
                    }

                    blockquote:not([style]) {
                        color: #a1a1a6;
                    }
                }

                /* Print styles */
                @media print {
                    .slide-container {
                        height: auto;
                        page-break-inside: avoid;
                    }
                }

                /* Custom slide styles can be added here */
                \(customCSS())
            </style>
            <script>
                // Prevent context menu on long press (for presentations)
                document.addEventListener('contextmenu', function(e) {
                    if (\(isPreview)) {
                        e.preventDefault();
                    }
                });

                // Handle touch events for presentations
                document.addEventListener('DOMContentLoaded', function() {
                    // Add fade-in animation to content if no existing animations
                    const content = document.querySelector('.slide-content');
                    if (content && !content.style.animation) {
                        content.classList.add('fade-in');
                    }

                    // Auto-play videos if in presentation mode
                    if (!\(isPreview)) {
                        const videos = document.querySelectorAll('video');
                        videos.forEach(video => {
                            video.setAttribute('playsinline', '');
                            video.setAttribute('webkit-playsinline', '');
                        });
                    }

                    // Adjust font sizes based on content
                    adjustFontSizes();
                });

                function adjustFontSizes() {
                    const container = document.querySelector('.slide-content');
                    if (!container) return;

                    const containerHeight = container.offsetHeight;
                    const windowHeight = window.innerHeight;

                    // If content is too tall, reduce font sizes
                    if (containerHeight > windowHeight * 0.9) {
                        container.style.fontSize = '0.9em';
                    }
                }

                // Handle window resize
                window.addEventListener('resize', function() {
                    adjustFontSizes();
                });
            </script>
        </head>
        <body>
            <div class="slide-container">
                <div class="slide-content">
                    \(htmlContent)
                </div>
            </div>
        </body>
        </html>
        """
    }

    private func customCSS() -> String {
        // Add any custom CSS based on presentation type or theme
        return """
        /* Custom presentation styles */
        .highlight {
            background-color: #ffeb3b;
            padding: 0.2rem 0.4rem;
            border-radius: 4px;
        }

        .emphasis {
            color: #007AFF;
            font-weight: 600;
        }

        .center {
            text-align: center;
        }

        .left {
            text-align: left;
        }

        .right {
            text-align: right;
        }
        """
    }

    class Coordinator: NSObject, WKNavigationDelegate, UIScrollViewDelegate {
        let parent: EnhancedSlideView

        init(_ parent: EnhancedSlideView) {
            self.parent = parent
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Disable zoom if not allowed
            if !parent.allowsZoom {
                webView.evaluateJavaScript("""
                    document.addEventListener('gesturestart', function(e) {
                        e.preventDefault();
                    });
                    document.addEventListener('gesturechange', function(e) {
                        e.preventDefault();
                    });
                    document.addEventListener('gestureend', function(e) {
                        e.preventDefault();
                    });
                """)
            }

            // Adjust content to fit frame
            webView.evaluateJavaScript("""
                function adjustToFrame() {
                    const container = document.querySelector('.slide-container');
                    const content = document.querySelector('.slide-content');
                    if (container && content) {
                        const containerRect = container.getBoundingClientRect();
                        const contentRect = content.getBoundingClientRect();

                        // Scale content to fit if it's too large
                        if (contentRect.height > containerRect.height * 0.9) {
                            const scale = (containerRect.height * 0.9) / contentRect.height;
                            content.style.transform = `scale(${scale})`;
                            content.style.transformOrigin = 'center center';
                        }
                    }
                }

                adjustToFrame();
                window.addEventListener('resize', adjustToFrame);
            """)
        }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            // Handle zoom events if needed
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? {
            return parent.allowsZoom ? scrollView.subviews.first : nil
        }
    }
}

// MARK: - Color Extension
extension Color {
    func toHex() -> String {
        let uiColor = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)

        let r = Int(red * 255)
        let g = Int(green * 255)
        let b = Int(blue * 255)

        return String(format: "#%02X%02X%02X", r, g, b)
    }
}

// MARK: - Document Picker
struct DocumentPicker: UIViewControllerRepresentable {
    let allowedContentTypes: [UTType]
    let allowsMultipleSelection: Bool
    let onDocumentsPicked: ([URL]) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: allowedContentTypes, asCopy: true)
        picker.allowsMultipleSelection = allowsMultipleSelection
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {
        // No updates needed
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPicker

        init(_ parent: DocumentPicker) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            parent.onDocumentsPicked(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            // Handle cancellation if needed
        }
    }
}

// YouTube URL detection regex for video embedding support
private let youTubeRegex = #"^.*((youtu\.be\/)|(v\/)|(\/u\/\w\/)|(embed\/)|(watch\?))\??v?=?([^#&?]*).*"#
#Preview {
    VStack {
        EnhancedSlideView(
            htmlContent: """
            <h1>Sample Slide</h1>
            <p>This is a sample slide with <span class="highlight">highlighted text</span> and <span class="emphasis">emphasized content</span>.</p>
            <ul>
                <li>First point</li>
                <li>Second point</li>
                <li>Third point</li>
            </ul>
            """,
            isPreview: true,
            availableSize: CGSize(width: 400, height: 300)
        )
        .frame(height: 300)
        .border(.gray)

        EnhancedSlideView(
            htmlContent: """
            <h2>Full Size Slide</h2>
            <p>This slide demonstrates full-size rendering with proper frame adjustment.</p>
            """,
            isPreview: false,
            availableSize: CGSize(width: 800, height: 600),
            allowsZoom: true,
            allowsScrolling: true
        )
        .frame(height: 400)
        .border(.blue)
    }
    .padding()
}
