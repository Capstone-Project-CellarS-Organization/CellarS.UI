import PDFKit
import SwiftUI

struct BookReaderView: View {
    let fileURL: URL
    let title: String

    var body: some View {
        PDFDocumentView(fileURL: fileURL)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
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
