import PDFKit
import SwiftUI

struct BookReaderView: View {
    let fileURL: URL
    let title: String
    let watermark: String

    var body: some View {
        ZStack {
            PDFDocumentView(fileURL: fileURL)
            WatermarkOverlay(text: watermark)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct WatermarkOverlay: View {
    let text: String

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 110) {
                ForEach(0..<7, id: \.self) { _ in
                    HStack(spacing: 55) {
                        ForEach(0..<3, id: \.self) { _ in
                            Text(text)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.secondary.opacity(0.22))
                        }
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .rotationEffect(.degrees(-28))
        }
    }
}

private struct PDFDocumentView: UIViewRepresentable {
    let fileURL: URL

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = PDFDocument(url: fileURL)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if view.document?.documentURL != fileURL {
            view.document = PDFDocument(url: fileURL)
        }
    }
}
