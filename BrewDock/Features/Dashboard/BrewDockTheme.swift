import SwiftUI

enum BrewDockTheme {
    static let accent = Color(red: 0.18, green: 0.38, blue: 0.27)
    static let accentSoft = Color(red: 0.82, green: 0.91, blue: 0.86)
    static let panel = Color(nsColor: .controlBackgroundColor)
    static let raisedPanel = Color(nsColor: .textBackgroundColor)
    static let separator = Color(nsColor: .separatorColor)
    static let quietText = Color(nsColor: .secondaryLabelColor)

    static func color(for status: BrewServiceStatus) -> Color {
        switch status {
        case .started:
            .green
        case .stopped:
            .secondary
        case .error:
            .red
        case .unknown:
            .orange
        }
    }

    static func symbol(for status: BrewServiceStatus) -> String {
        switch status {
        case .started:
            "checkmark.circle.fill"
        case .stopped:
            "stop.circle.fill"
        case .error:
            "exclamationmark.triangle.fill"
        case .unknown:
            "questionmark.circle.fill"
        }
    }
}

struct InspectorPanel<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                Text(title)
                    .font(.headline)
            }

            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BrewDockTheme.panel, in: RoundedRectangle(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .stroke(BrewDockTheme.separator.opacity(0.55))
        }
    }
}
