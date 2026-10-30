import SwiftUI
import UIKit

struct BookCoverView: View {
    let source: String?
    var contentMode: ContentMode = .fit
    var cornerRadius: CGFloat = 8

    private var value: String? {
        guard let text = source?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            return nil
        }

        return text
    }

    private var remoteURL: URL? {
        guard let value,
              let url = URL(string: value),
              let scheme = url.scheme?.lowercased(),
              ["https", "http"].contains(scheme),
              let host = url.host,
              !host.isEmpty else {
            return nil
        }

        return url
    }

    private var bundledImage: UIImage? {
        guard let value,
              !value.contains(":"),
              !value.contains("/") else {
            return nil
        }

        return UIImage(named: value)
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(uiColor: .secondarySystemBackground)
                cover
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
            .clipped()
            .clipShape(
                RoundedRectangle(cornerRadius: cornerRadius)
            )
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var cover: some View {
        if let url = remoteURL {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    rendered(image)
                } else {
                    placeholder
                }
            }
            .id(url)
        } else if let image = bundledImage {
            rendered(Image(uiImage: image))
        } else {
            placeholder
        }
    }

    private func rendered(_ image: Image) -> some View {
        image
            .resizable()
            .aspectRatio(contentMode: contentMode)
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
    }

    private var placeholder: some View {
        ZStack {
            Color.accentColor.opacity(0.12)

            Image(systemName: "book.closed.fill")
                .font(.system(size: 28))
                .foregroundStyle(.secondary)
        }
    }
}
