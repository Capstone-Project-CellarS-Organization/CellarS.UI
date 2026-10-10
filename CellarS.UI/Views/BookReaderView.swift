//
//  BookReaderView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//
import PDFKit
import SwiftUI
import UIKit

// MARK: - Highlight Colors
private enum HighlightColor: String, CaseIterable, Identifiable {
    case yellow, green, pink, blue, purple
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var uiColor: UIColor {
        switch self {
        case .yellow: return .systemYellow
        case .green: return .systemGreen
        case .pink: return .systemPink
        case .blue: return .systemBlue
        case .purple: return .systemPurple
        }

    }

    var swatch: Color { Color(uiColor: uiColor) }
    // Persist stable color identifiers; legacy annotations default to yellow.
    static func matching(_ color: UIColor) -> HighlightColor {
        let source = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard source.getRed(&r, green: &g, blue: &b, alpha: &a) else { return .yellow }
        return allCases.min { lhs, rhs in
            func distance(_ choice: HighlightColor) -> CGFloat {
                let c = choice.uiColor.resolvedColor(
                    with: UITraitCollection(userInterfaceStyle: .light))
                var cr: CGFloat = 0
                var cg: CGFloat = 0
                var cb: CGFloat = 0
                var ca: CGFloat = 0
                guard c.getRed(&cr, green: &cg, blue: &cb, alpha: &ca) else {
                    return .greatestFiniteMagnitude
                }

                return pow(r - cr, 2) + pow(g - cg, 2) + pow(b - cb, 2)
            }

            return distance(lhs) < distance(rhs)
        } ?? .yellow
    }

}

// MARK: - Reader
struct BookReaderView: View {
    let fileURL: URL
    let title: String
    @StateObject private var ttsService = TextToSpeechService()
    @State private var isSimplifying = false
    @State private var originalText = ""
    @State private var simplifiedText = ""
    @State private var showSimplifySheet = false
    @State private var simplifyError: String?
    // Keep the same PDFView instance while SwiftUI updates the reader.
    @State private var pdfView = ReaderPDFView()
    var body: some View {
        PDFDocumentView(fileURL: fileURL, pdfView: pdfView)
            .onAppear {
                configureSelectionMenu()
                restoreHighlights()
            }
            .overlay(alignment: .bottom) {
                if ttsService.isLoading || ttsService.isPlaying {
                    ttsPlaybackControls
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .onDisappear {
                ttsService.stop()
            }
            .sheet(isPresented: $showSimplifySheet) {
                AISimplifyResultView(
                    originalText: originalText,
                    simplifiedText: simplifiedText
                )
            }
            .alert(
                "AI Simplify",
                isPresented: Binding(
                    get: { simplifyError != nil },
                    set: { if !$0 { simplifyError = nil } }
                )
            ) {
                Button("OK", role: .cancel) {
                    simplifyError = nil
                }
            } message: {
                Text(simplifyError ?? "")
            }
    }

    // MARK: - TTS Playback Controls

    private var ttsPlaybackControls: some View {
        HStack(spacing: 12) {
            if ttsService.isLoading {
                ProgressView()
                Text("Preparing audio...")
                    .font(.subheadline)
            } else {
                Image(systemName: "speaker.wave.2.fill")
                    .foregroundStyle(.blue)
                Text("Reading aloud")
                    .font(.subheadline)
            }

            Spacer(minLength: 8)

            Button {
                ttsService.stop()
            } label: {
                Label("Stop", systemImage: "stop.fill")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .accessibilityLabel("Stop reading aloud")
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 6)
    }

    // MARK: - Native PDF Selection Menu
    private func configureSelectionMenu() {
        pdfView.onHighlight = { colorName in
            guard let color = HighlightColor(rawValue: colorName) else { return }
            highlightSelectedText(color: color)
        }
        pdfView.onRemoveHighlight = { removeSelectedHighlights() }
        pdfView.onSimplify = { simplifySelectedText() }
        pdfView.onSpeak = { listenToText() }
    }

    // MARK: - AI Simplify
    private func simplifySelectedText() {
        guard let selection = pdfView.currentSelection,
            let selectedText = selection.string,
            !selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            simplifyError = "Please select some text first."
            return
        }

        originalText = selectedText
        isSimplifying = true
        Task {
            do {
                let result = try await AISimplifyService.shared.simplify(text: selectedText)
                await MainActor.run {
                    simplifiedText = result
                    isSimplifying = false
                    showSimplifySheet = true
                }

            } catch {
                await MainActor.run {
                    isSimplifying = false
                    simplifyError = "Unable to simplify the selected text. Please try again."
                }

                print("AI Simplify failed: \(error.localizedDescription)")
            }

        }

    }

    // MARK: - Text to Speech
    private func listenToText() {
        if ttsService.isPlaying {
            ttsService.stop()
            return
        }

        if let selectedText = pdfView.currentSelection?.string,
            !selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        {
            Task { await ttsService.speak(selectedText) }
            return
        }

        guard let pageText = pdfView.currentPage?.string,
            !pageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            print("No readable text found")
            return
        }

        Task { await ttsService.speak(pageText) }
    }

    // MARK: - Highlight
    private func highlightSelectedText(color: HighlightColor) {
        guard let selection = pdfView.currentSelection,
            let text = selection.string,
            !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            print("Select text before highlighting")
            return
        }

        let lineSelections = selection.selectionsByLine()
        guard !lineSelections.isEmpty else { return }
        // First collect overlapping highlights. A different color replaces
        // the old highlight rather than merely deleting it.
        let overlapping = overlappingHighlights(for: lineSelections)
        for (page, annotation) in overlapping {
            page.removeAnnotation(annotation)
        }

        for lineSelection in lineSelections {
            for page in lineSelection.pages {
                let bounds = lineSelection.bounds(for: page)
                guard !bounds.isEmpty else { continue }
                let annotation = PDFAnnotation(
                    bounds: bounds,
                    forType: .highlight,
                    withProperties: nil
                )
                annotation.color = color.uiColor.withAlphaComponent(0.5)
                page.addAnnotation(annotation)
            }

        }

        pdfView.clearSelection()
        saveHighlights()
    }

    private func removeSelectedHighlights() {
        guard let selection = pdfView.currentSelection else {
            print("Select highlighted text to remove")
            return
        }

        let overlapping = overlappingHighlights(for: selection.selectionsByLine())
        guard !overlapping.isEmpty else { return }
        for (page, annotation) in overlapping {
            page.removeAnnotation(annotation)
        }

        pdfView.clearSelection()
        saveHighlights()
    }

    private func overlappingHighlights(
        for lineSelections: [PDFSelection]
    ) -> [(PDFPage, PDFAnnotation)] {
        var result: [(PDFPage, PDFAnnotation)] = []
        var seen = Set<ObjectIdentifier>()
        for lineSelection in lineSelections {
            for page in lineSelection.pages {
                let selectedBounds = lineSelection.bounds(for: page)
                guard !selectedBounds.isEmpty else { continue }
                for annotation in page.annotations where annotation.type == "Highlight" {
                    let identifier = ObjectIdentifier(annotation)
                    if annotation.bounds.intersects(selectedBounds),
                        seen.insert(identifier).inserted
                    {
                        result.append((page, annotation))
                    }

                }

            }

        }

        return result
    }

    // MARK: - Save / Restore Highlights
    private func saveHighlights() {
        guard let document = pdfView.document else { return }
        var savedHighlights: [SavedHighlight] = []
        for pageIndex in 0..<document.pageCount {
            guard let page = document.page(at: pageIndex) else { continue }
            for annotation in page.annotations where annotation.type == "Highlight" {
                let bounds = annotation.bounds
                savedHighlights.append(
                    SavedHighlight(
                        pageIndex: pageIndex,
                        x: bounds.origin.x,
                        y: bounds.origin.y,
                        width: bounds.width,
                        height: bounds.height,
                        color: HighlightColor.matching(annotation.color).rawValue
                    )
                )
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

    private func restoreHighlights() {
        guard let document = pdfView.document,
            let data = UserDefaults.standard.data(forKey: highlightStorageKey)
        else {
            return
        }

        do {
            let savedHighlights = try JSONDecoder().decode([SavedHighlight].self, from: data)
            for saved in savedHighlights {
                guard let page = document.page(at: saved.pageIndex) else { continue }
                let bounds = CGRect(
                    x: saved.x,
                    y: saved.y,
                    width: saved.width,
                    height: saved.height
                )
                // Avoid duplicate annotations when the view appears again.
                let alreadyExists = page.annotations.contains {
                    $0.type == "Highlight"
                        && abs($0.bounds.minX - bounds.minX) < 0.5
                        && abs($0.bounds.minY - bounds.minY) < 0.5
                        && abs($0.bounds.width - bounds.width) < 0.5
                        && abs($0.bounds.height - bounds.height) < 0.5
                }

                if alreadyExists { continue }
                let annotation = PDFAnnotation(
                    bounds: bounds,
                    forType: .highlight,
                    withProperties: nil
                )
                let color = HighlightColor(rawValue: saved.color ?? "yellow") ?? .yellow
                annotation.color = color.uiColor.withAlphaComponent(0.5)
                page.addAnnotation(annotation)
            }

            print("Restored \(savedHighlights.count) highlight(s)")
        } catch {
            print("Failed to restore highlights: \(error)")
        }

    }

    private var highlightStorageKey: String {
        "highlights_\(fileURL.lastPathComponent)"
    }

}

// MARK: - AI Simplify Result
private struct AISimplifyResultView: View {
    let originalText: String
    let simplifiedText: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Original", systemImage: "doc.text")
                            .font(.headline)
                        Text(originalText)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }

                    Divider()
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Simplified", systemImage: "sparkles")
                            .font(.headline)
                        Text(simplifiedText)
                            .font(.body)
                            .textSelection(.enabled)
                    }

                }

                .padding()
            }

            .navigationTitle("AI Simplify")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }

            }

        }

    }

}

// MARK: - Highlight Storage Model
private struct SavedHighlight: Codable {
    let pageIndex: Int
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat
    // Optional so older saved highlights (without a color field) still decode.
    let color: String?
}

// MARK: - PDFKit Wrapper
private struct PDFDocumentView: UIViewRepresentable {
    let fileURL: URL
    let pdfView: ReaderPDFView
    func makeUIView(context: Context) -> ReaderPDFView {
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.document = PDFDocument(url: fileURL)
        return pdfView
    }

    func updateUIView(_ view: ReaderPDFView, context: Context) {
        if view.document?.documentURL != fileURL {
            view.document = PDFDocument(url: fileURL)
        }

    }

}

// MARK: - PDFKit selection menu (iOS 16+)
// PDFKit owns some of its text-selection responders. Menu behavior can
// vary between iOS versions; test selection actions on the target device.
private final class ReaderPDFView: PDFView {
    var onHighlight: ((String) -> Void)?
    var onRemoveHighlight: (() -> Void)?
    var onSimplify: (() -> Void)?
    var onSpeak: (() -> Void)?
    override func buildMenu(with builder: UIMenuBuilder) {
        super.buildMenu(with: builder)
        guard builder.system == .context else { return }
        let colorActions = ["yellow", "green", "pink", "blue", "purple"].map { color in
            UIAction(title: color.capitalized) { [weak self] _ in
                self?.onHighlight?(color)
            }
        }
        let highlightMenu = UIMenu(
            title: "Highlight", image: UIImage(systemName: "highlighter"), children: colorActions)
        let remove = UIAction(title: "Remove Highlight", image: UIImage(systemName: "eraser")) {
            [weak self] _ in
            self?.onRemoveHighlight?()
        }
        let simplify = UIAction(title: "AI Simplify", image: UIImage(systemName: "sparkles")) {
            [weak self] _ in
            self?.onSimplify?()
        }
        let listen = UIAction(title: "Read Aloud", image: UIImage(systemName: "speaker.wave.2")) {
            [weak self] _ in
            self?.onSpeak?()
        }
        let custom = UIMenu(
            title: "CellarS", options: .displayInline,
            children: [highlightMenu, remove, simplify, listen])
        builder.insertChild(custom, atStartOfMenu: .standardEdit)
    }
}
