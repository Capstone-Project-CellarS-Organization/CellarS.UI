import PDFKit
import SwiftUI

struct BookReaderView: View {
    let fileURL: URL
    let title: String

    private let pdfView = PDFView()

    var body: some View {
        VStack(spacing: 0) {

            PDFDocumentView(
                fileURL: fileURL,
                pdfView: pdfView
            )

            HStack {
                Button {
                    highlightSelectedText()
                } label: {
                    Label("Highlight", systemImage: "highlighter")
                        .font(.headline)
                }

                Spacer()
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            restoreHighlights()
        }
    }

    // MARK: - Highlight Toggle

    private func highlightSelectedText() {
        guard let selection = pdfView.currentSelection else {
            print("No text selected")
            return
        }

        let lineSelections = selection.selectionsByLine()

        var highlightsToRemove: [(PDFPage, PDFAnnotation)] = []

        // Check whether selected text already contains a highlight
        for lineSelection in lineSelections {
            for page in lineSelection.pages {
                let selectedBounds = lineSelection.bounds(for: page)

                guard !selectedBounds.isEmpty else {
                    continue
                }

                for annotation in page.annotations {
                    guard annotation.type == "Highlight" else {
                        continue
                    }

                    if annotation.bounds.intersects(selectedBounds) {
                        highlightsToRemove.append((page, annotation))
                    }
                }
            }
        }

        // MARK: Remove Highlight

        if !highlightsToRemove.isEmpty {
            var removedAnnotations = Set<ObjectIdentifier>()

            for (page, annotation) in highlightsToRemove {
                let identifier = ObjectIdentifier(annotation)

                guard !removedAnnotations.contains(identifier) else {
                    continue
                }

                page.removeAnnotation(annotation)
                removedAnnotations.insert(identifier)
            }

            pdfView.clearSelection()

            saveHighlights()

            print("Highlight removed and saved")

            return
        }

        // MARK: Add Highlight

        for lineSelection in lineSelections {
            for page in lineSelection.pages {
                let bounds = lineSelection.bounds(for: page)

                guard !bounds.isEmpty else {
                    continue
                }

                let annotation = PDFAnnotation(
                    bounds: bounds,
                    forType: .highlight,
                    withProperties: nil
                )

                annotation.color = UIColor.yellow.withAlphaComponent(0.5)

                page.addAnnotation(annotation)
            }
        }

        pdfView.clearSelection()

        saveHighlights()

        print("Highlight added and saved")
    }

    // MARK: - Save Highlights

    private func saveHighlights() {
        guard let document = pdfView.document else {
            return
        }

        var savedHighlights: [SavedHighlight] = []

        for pageIndex in 0..<document.pageCount {
            guard let page = document.page(at: pageIndex) else {
                continue
            }

            for annotation in page.annotations {
                guard annotation.type == "Highlight" else {
                    continue
                }

                let bounds = annotation.bounds

                let highlight = SavedHighlight(
                    pageIndex: pageIndex,
                    x: bounds.origin.x,
                    y: bounds.origin.y,
                    width: bounds.width,
                    height: bounds.height
                )

                savedHighlights.append(highlight)
            }
        }

        do {
            let data = try JSONEncoder().encode(savedHighlights)
            UserDefaults.standard.set(data, forKey: highlightStorageKey)

            print("Saved \(savedHighlights.count) highlight(s)")
        } catch {
            print("Failed to save highlights: \(error)")
        }
    }

    // MARK: - Restore Highlights

    private func restoreHighlights() {
        guard let document = pdfView.document else {
            return
        }

        guard let data = UserDefaults.standard.data(
            forKey: highlightStorageKey
        ) else {
            print("No saved highlights")
            return
        }

        do {
            let savedHighlights = try JSONDecoder().decode(
                [SavedHighlight].self,
                from: data
            )

            for savedHighlight in savedHighlights {
                guard let page = document.page(
                    at: savedHighlight.pageIndex
                ) else {
                    continue
                }

                let bounds = CGRect(
                    x: savedHighlight.x,
                    y: savedHighlight.y,
                    width: savedHighlight.width,
                    height: savedHighlight.height
                )

                let annotation = PDFAnnotation(
                    bounds: bounds,
                    forType: .highlight,
                    withProperties: nil
                )

                annotation.color = UIColor.yellow.withAlphaComponent(0.5)

                page.addAnnotation(annotation)
            }

            print("Restored \(savedHighlights.count) highlight(s)")

        } catch {
            print("Failed to restore highlights: \(error)")
        }
    }

    // MARK: - Storage Key

    private var highlightStorageKey: String {
        "highlights_\(fileURL.lastPathComponent)"
    }
}


    // MARK: - Highlight Model

    private struct SavedHighlight: Codable {
        let pageIndex: Int

        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat
}


    // MARK: - PDFKit Wrapper

    private struct PDFDocumentView: UIViewRepresentable {
        let fileURL: URL
        let pdfView: PDFView

        func makeUIView(context: Context) -> PDFView {
            pdfView.autoScales = true
            pdfView.displayMode = .singlePageContinuous
            pdfView.displayDirection = .vertical

            pdfView.document = PDFDocument(url: fileURL)

            return pdfView
        }

        func updateUIView(_ view: PDFView, context: Context) {
            if view.document?.documentURL != fileURL {
                view.document = PDFDocument(url: fileURL)
            }
        }
}
