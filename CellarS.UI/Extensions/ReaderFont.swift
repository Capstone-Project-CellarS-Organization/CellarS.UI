import SwiftUI

private struct ReaderFontChoiceKey: EnvironmentKey {
    static let defaultValue: ReaderFontChoice = .system
}

extension EnvironmentValues {
    var readerFontChoice: ReaderFontChoice {
        get { self[ReaderFontChoiceKey.self] }
        set { self[ReaderFontChoiceKey.self] = newValue }
    }
}

extension ReaderFontChoice {
    func font(for style: Font.TextStyle) -> Font {
        switch self {
        case .system:
            return .system(style)

        case .serif:
            return .system(style, design: .serif)

        case .rounded:
            return .system(style, design: .rounded)

        case .monospaced:
            return .system(style, design: .monospaced)

        case .openDyslexic:
            return .custom(
                "OpenDyslexic-Regular",
                size: Self.pointSize(for: style),
                relativeTo: style
            )
        }
    }

    private static func pointSize(
        for style: Font.TextStyle
    ) -> CGFloat {
        switch style {
        case .largeTitle: return 34
        case .title: return 28
        case .title2: return 22
        case .title3: return 20
        case .headline, .body: return 17
        case .callout: return 16
        case .subheadline: return 15
        case .footnote: return 13
        case .caption: return 12
        case .caption2: return 11
        @unknown default: return 17
        }
    }
}

private struct ReaderFont: ViewModifier {
    @Environment(\.readerFontChoice) private var choice

    let style: Font.TextStyle

    func body(content: Content) -> some View {
        content.font(choice.font(for: style))
    }
}

extension View {
    func readerFont(
        _ style: Font.TextStyle = .body
    ) -> some View {
        modifier(ReaderFont(style: style))
    }
}
