import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    let actionTitle: String?
    let action: (() -> Void)?

    init(
        icon: String,
        title: String,
        subtitle: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 64, weight: .light))
                    .foregroundStyle(.secondary)

                VStack(spacing: 8) {
                    Text(title)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
            }

            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                        Text(actionTitle)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(.blue, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Predefined Empty States

extension EmptyStateView {
    static func noPresentations(onImport: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            icon: "doc.badge.plus",
            title: "No Presentations",
            subtitle: "Import your first HTML presentation to get started with professional slide shows.",
            actionTitle: "Import Presentation",
            action: onImport
        )
    }

    static func noSearchResults(searchTerm: String) -> EmptyStateView {
        EmptyStateView(
            icon: "magnifyingglass",
            title: "No Results",
            subtitle: "No presentations found for '\(searchTerm)'. Try adjusting your search terms."
        )
    }

    static func noSlides() -> EmptyStateView {
        EmptyStateView(
            icon: "doc.text",
            title: "No Slides",
            subtitle: "This presentation doesn't contain any slides. Please check the HTML file format."
        )
    }

    static func noExternalDisplay() -> EmptyStateView {
        EmptyStateView(
            icon: "tv.slash",
            title: "No External Display",
            subtitle: "Connect an external display or use AirPlay to start presenting."
        )
    }
}

#Preview {
    VStack {
        EmptyStateView.noPresentations(onImport: {})

        Divider()

        EmptyStateView.noSearchResults(searchTerm: "test")
    }
}
