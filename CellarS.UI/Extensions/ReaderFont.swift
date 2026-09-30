//
//  ReaderFont.swift
//  CellarS.UI
//
//  Created by Astor Song on 2026-09-30.
//

import SwiftUI

private struct UseDyslexicFontKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var useDyslexicFont: Bool {
        get { self[UseDyslexicFontKey.self] }
        set { self[UseDyslexicFontKey.self] = newValue }
    }
}

private struct ReaderFont: ViewModifier {
    @Environment(\.useDyslexicFont) private var enabled

    let style: Font.TextStyle

    private var pointSize: CGFloat {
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

    func body(content: Content) -> some View {
        content.font(
            enabled
                ? .custom(
                    "OpenDyslexic-Regular",
                    size: pointSize,
                    relativeTo: style
                )
                : .system(style)
        )
    }
}

extension View {
    func readerFont(_ style: Font.TextStyle = .body) -> some View {
        modifier(ReaderFont(style: style))
    }
}
