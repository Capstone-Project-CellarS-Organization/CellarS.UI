//
//  SamplePDFTestView.swift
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
struct InteractivePDFReaderView: View {
    let fileURL: URL
    let title: String
    let storageID: String
    var onProgressChanged: ((Int, Int) -> Void)? = nil
    @StateObject private var ttsService = TextToSpeechService()
    @State private var isSimplifying = false
    @State private var originalText = ""
    @State private var simplifiedText = ""
    @State private var showSimplifySheet = false
    @State private var showClearAllConfirmation = false
    @State private var simplifyError: String?
    @State private var isExplaining = false
    @State private var explainOriginalText = ""
    @State private var explanationText = ""
    @State private var showExplainSheet = false
    @State private var explainError: String?
    @State private var pdfView = ReaderPDFView()
    @State private var notesStore: ReaderNotesStore?
    @State private var showNotesSheet = false
    @State private var showNoteEditor = false
    @State private var noteSelectedText: String?
    @State private var notePageIndex: Int?
    var body: some View {
        PDFDocumentView(
            fileURL: fileURL,
            pdfView: pdfView,
            onDocumentLoaded: {
                configureProgressTracking()
                restoreHighlights()
                restoreReadingProgress()

                // Record activity even when the user stays on the first page.
                DispatchQueue.main.async {
                    saveReadingProgress()
                }
            }
        )
            .onAppear {
                if notesStore == nil {
                    notesStore = ReaderNotesStore(bookID: storageID)
                }
                
                configureSelectionMenu()
                configureProgressTracking()
            }
            .overlay(alignment: .bottom) {
                if ttsService.isLoading || ttsService.isPlaying {
                    ttsPlaybackControls
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                }
            }
            .overlay {
                if isExplaining || isSimplifying {
                    ZStack {
                        Color.black.opacity(0.25)
                            .ignoresSafeArea()

                        VStack(spacing: 16) {
                            ProgressView()
                                .controlSize(.large)

                            Text(
                                isExplaining
                                ? "AI is explaining..."
                                : "AI is simplifying..."
                            )
                            .font(.headline)

                            Text("Please wait a moment.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(28)
                        .background(
                            .regularMaterial,
                            in: RoundedRectangle(cornerRadius: 20)
                        )
                        .shadow(radius: 10)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showNotesSheet = true
                        } label: {
                            Label("My Notes", systemImage: "note.text")
                        }
                        
                        Divider()
                        
                        Button(role: .destructive) {
                            showClearAllConfirmation = true
                        } label: {
                            Label("Clear All Highlights", systemImage: "highlighter")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("Reader options")
                }
            }
            .confirmationDialog(
                "Clear All Highlights?",
                isPresented: $showClearAllConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear All Highlights", role: .destructive) {
                    clearAllHighlights()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will permanently remove all highlights from this book. This action cannot be undone.")
            }
            .onDisappear {
                saveReadingProgress()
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
            
            .sheet(isPresented: $showExplainSheet) {
                AIExplainResultView(
                    originalText: explainOriginalText,
                    explanation: explanationText
                )
            }
            .sheet(isPresented: $showNotesSheet) {
                ReaderNotesView(
                    store: notesStore ?? ReaderNotesStore(bookID: storageID),
                    onGoToPage: { pageIndex in
                        goToNotePage(pageIndex)
                    }
                )
            }
            .sheet(isPresented: $showNoteEditor) {
                ReaderNoteEditorView(
                    store: notesStore ?? ReaderNotesStore(bookID: storageID),
                    initialSelectedText: noteSelectedText,
                    initialPageIndex: notePageIndex
                )
            }
            .alert(
                "AI Explain",
                isPresented: Binding(
                    get: { explainError != nil },
                    set: { if !$0 { explainError = nil } }
                )
            ) {
                Button("OK", role: .cancel) {
                    explainError = nil
                }
            } message: {
                Text(explainError ?? "")
            }

    }
    
    // MARK: - Navigate to Note Page
    private func goToNotePage(_ pageIndex: Int) {
        guard let document = pdfView.document,
              pageIndex >= 0,
              pageIndex < document.pageCount,
              let page = document.page(at: pageIndex) else {
            return
        }

        showNotesSheet = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            pdfView.go(to: page)
            saveReadingProgress()
        }
    }

    // MARK: - Save Reading Progress
    private var readingProgressKey: String {
        "cellars.reader.\(storageID).progress"
    }

    private func configureProgressTracking() {
        pdfView.onPageChanged = { [self] in
            saveReadingProgress()
        }
    }

    private func saveReadingProgress() {
        guard let document = pdfView.document,
              let page = pdfView.currentPage else { return }
        let pageIndex = document.index(for: page)
        guard pageIndex >= 0 else { return }
        UserDefaults.standard.set(pageIndex, forKey: readingProgressKey)
        print("DEBUG PROGRESS SAVE: page \(pageIndex + 1)")
        onProgressChanged?(pageIndex + 1, document.pageCount)
    }

    private func restoreReadingProgress() {
        guard let document = pdfView.document,
              UserDefaults.standard.object(forKey: readingProgressKey) != nil else { return }
        let pageIndex = UserDefaults.standard.integer(forKey: readingProgressKey)
        guard pageIndex >= 0, pageIndex < document.pageCount,
              let page = document.page(at: pageIndex) else { return }
        pdfView.restorePageIndex = pageIndex
        // PDFView needs its layout before navigating to a saved page.
        DispatchQueue.main.async { [pdfView] in
            guard pdfView.document === document else { return }
            pdfView.go(to: page)
            pdfView.restorePageIndex = nil
            print("DEBUG PROGRESS RESTORE: page \(pageIndex + 1)")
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
        pdfView.onExplain = { explainSelectedText() }
        pdfView.onAddToNotes = { addSelectedTextToNotes() }
        pdfView.onSpeak = { listenToText() }
        pdfView.onHighlightTapped = { text, pageIndex in
            noteSelectedText = text
            notePageIndex = pageIndex

            if notesStore == nil {
                notesStore = ReaderNotesStore(bookID: storageID)
            }

            showNoteEditor = true
        }
    }
    

    // MARK: - Add to Notes
    private func addSelectedTextToNotes() {
        let selectedText = pdfView.cachedSelectedText
            ?? pdfView.currentSelection?.string

        guard let text = selectedText?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            print("DEBUG NOTES: No selected text available")
            return
        }

        noteSelectedText = text
        notePageIndex = pdfView.cachedSelectedPageIndex

        if notesStore == nil {
            notesStore = ReaderNotesStore(bookID: storageID)
        }

        print("DEBUG NOTES: Selected text = \(text)")
        print("DEBUG NOTES: Page = \(notePageIndex ?? -1)")

        showNoteEditor = true

        pdfView.cachedSelectedText = nil
        pdfView.cachedSelectedPageIndex = nil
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
    
    // MARK: - AI Explain
    private func explainSelectedText() {
        guard !isExplaining,
              let selectedText = pdfView.currentSelection?.string,
              !selectedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            if !isExplaining {
                explainError = "Please select some text first."
            }
            return
        }

        explainOriginalText = selectedText
        isExplaining = true

        Task {
            do {
                let result = try await AISimplifyService.shared.explain(
                    text: selectedText
                )

                await MainActor.run {
                    explanationText = result
                    isExplaining = false
                    showExplainSheet = true
                }
            } catch {
                await MainActor.run {
                    isExplaining = false
                    explainError = "Unable to explain the selected text. Please try again."
                }

                print("AI Explain failed: \(error.localizedDescription)")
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

        let highlightGroupID = UUID().uuidString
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
                annotation.userName = highlightGroupID
                page.addAnnotation(annotation)
            }

        }

        pdfView.clearSelection()
        saveHighlights()
    }

    private func removeSelectedHighlights() {
        guard let selection = pdfView.currentSelection else {
            print("DEBUG REMOVE: No text selection was available")
            return
        }

        let lineSelections = selection.selectionsByLine()
        guard !lineSelections.isEmpty else {
            print("DEBUG REMOVE: Selected text has no line bounds")
            return
        }

        guard let document = pdfView.document else { return }

        // Remove matching highlights from the persisted model first. PDFKit
        // annotations are then rebuilt from that authoritative saved state.
        var highlights = storedHighlights() ?? collectHighlights(from: document)
        let before = highlights.count

        highlights.removeAll { saved in
            guard let page = document.page(at: saved.pageIndex) else { return false }
            let savedBounds = CGRect(
                x: saved.x, y: saved.y,
                width: saved.width, height: saved.height
            )
            return lineSelections.contains { line in
                line.pages.contains(where: { $0 === page })
                    && savedBounds.intersects(line.bounds(for: page))
            }
        }

        let removed = before - highlights.count
        print("DEBUG REMOVE: Matched \(removed) of \(before) saved annotations")
        guard removed > 0 else { return }

        guard persistHighlights(highlights) else { return }
        applyHighlights(highlights, to: document)
        pdfView.clearSelection()
        pdfView.setNeedsDisplay()
    }

    // MARK: - Clear All Highlights
    private func clearAllHighlights() {
        guard let document = pdfView.document else { return }

        for pageIndex in 0..<document.pageCount {
            guard let page = document.page(at: pageIndex) else { continue }
            let highlights = page.annotations.filter { $0.type == "Highlight" }
            for annotation in highlights {
                page.removeAnnotation(annotation)
            }
        }

        pdfView.clearSelection()
        // Store an explicit empty list for this book immediately.
        do {
            let emptyHighlights = try JSONEncoder().encode([SavedHighlight]())
            UserDefaults.standard.set(emptyHighlights, forKey: highlightStorageKey)
        } catch {
            print("Failed to clear saved highlights: \(error)")
        }
        pdfView.setNeedsDisplay()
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
    private func collectHighlights(from document: PDFDocument) -> [SavedHighlight] {
        var result: [SavedHighlight] = []
        for pageIndex in 0..<document.pageCount {
            guard let page = document.page(at: pageIndex) else { continue }
            for annotation in page.annotations where annotation.type == "Highlight" {
                let bounds = annotation.bounds
                result.append(SavedHighlight(
                    pageIndex: pageIndex,
                    x: bounds.origin.x,
                    y: bounds.origin.y,
                    width: bounds.width,
                    height: bounds.height,
                    color: HighlightColor.matching(annotation.color).rawValue,
                    groupID: annotation.userName
                ))
            }
        }
        return result
    }

    private func storedHighlights() -> [SavedHighlight]? {
        guard let data = UserDefaults.standard.data(forKey: highlightStorageKey) else {
            return nil
        }
        do {
            return try JSONDecoder().decode([SavedHighlight].self, from: data)
        } catch {
            print("Failed to decode saved highlights: \(error)")
            return nil
        }
    }

    @discardableResult
    private func persistHighlights(_ highlights: [SavedHighlight]) -> Bool {
        do {
            let data = try JSONEncoder().encode(highlights)
            UserDefaults.standard.set(data, forKey: highlightStorageKey)
            print("Saved \(highlights.count) highlight(s)")
            print("DEBUG SAVE: \(highlights.map { "\($0.pageIndex)-\($0.color ?? "nil")" })")
            return true
        } catch {
            print("Failed to save highlights: \(error)")
            return false
        }
    }

    private func applyHighlights(_ highlights: [SavedHighlight], to document: PDFDocument) {
        for pageIndex in 0..<document.pageCount {
            guard let page = document.page(at: pageIndex) else { continue }
            for annotation in page.annotations.filter({ $0.type == "Highlight" }) {
                page.removeAnnotation(annotation)
            }
        }

        for saved in highlights {
            guard let page = document.page(at: saved.pageIndex) else { continue }
            let bounds = CGRect(
                x: saved.x, y: saved.y,
                width: saved.width, height: saved.height
            )
            guard !bounds.isEmpty else { continue }
            let annotation = PDFAnnotation(
                bounds: bounds, forType: .highlight, withProperties: nil
            )
            let color = HighlightColor(rawValue: saved.color ?? "yellow") ?? .yellow
            annotation.color = color.uiColor.withAlphaComponent(0.5)
            annotation.userName = saved.groupID
            page.addAnnotation(annotation)
        }
    }

    private func saveHighlights() {
        guard let document = pdfView.document else { return }
        persistHighlights(collectHighlights(from: document))
    }

    private func restoreHighlights() {
        guard let document = pdfView.document,
              let highlights = storedHighlights() else { return }
        applyHighlights(highlights, to: document)
        print("Restored \(highlights.count) highlight(s)")
        print("DEBUG RESTORE: \(highlights.map { "\($0.pageIndex)-\($0.color ?? "nil")" })")
    }

    private var highlightStorageKey: String {
        "cellars.reader.\(storageID).highlights"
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


private struct AIExplainResultView: View {
    let originalText: String
    let explanation: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Label("Selected Text", systemImage: "doc.text")
                        .font(.headline)

                    Text(originalText)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)

                    Divider()

                    Label("AI Explanation", systemImage: "lightbulb")
                        .font(.headline)

                    Text(.init(explanation))
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .navigationTitle("AI Explain")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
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
    let color: String?
    let groupID: String?
}

// MARK: - PDFKit Wrapper
private struct PDFDocumentView: UIViewRepresentable {
    let fileURL: URL
    let pdfView: ReaderPDFView
    let onDocumentLoaded: () -> Void

    func makeUIView(context: Context) -> ReaderPDFView {
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.document = PDFDocument(url: fileURL)
        onDocumentLoaded()
        return pdfView
    }

    func updateUIView(_ view: ReaderPDFView, context: Context) {
        if view.document?.documentURL != fileURL {
            view.document = PDFDocument(url: fileURL)
            onDocumentLoaded()
        }

    }

}

// MARK: - PDFKit selection menu (iOS 16+)
private final class ReaderPDFView: PDFView {
    var onHighlight: ((String) -> Void)?
    var onHighlightTapped: ((String, Int) -> Void)?
    var onRemoveHighlight: (() -> Void)?
    var onSimplify: (() -> Void)?
    var onExplain: (() -> Void)?
    var onSpeak: (() -> Void)?
    var onAddToNotes: (() -> Void)?
    var onPageChanged: (() -> Void)?
    var cachedSelectedText: String?
    var cachedSelectedPageIndex: Int?
    var restorePageIndex: Int?

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureHighlightTap()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(pageDidChange),
            name: Notification.Name.PDFViewPageChanged,
            object: self
        )
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureHighlightTap()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(pageDidChange),
            name: Notification.Name.PDFViewPageChanged,
            object: self
        )
    }

    private func configureHighlightTap() {
        let tap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleHighlightTap(_:))
        )

        tap.cancelsTouchesInView = false
        tap.delegate = self
        addGestureRecognizer(tap)
    }

    @objc private func handleHighlightTap(
        _ gesture: UITapGestureRecognizer
    ) {
        guard gesture.state == .ended,
              let document = document else {
            return
        }

        let location = gesture.location(in: self)

        guard let page = page(
            for: location,
            nearest: false
        ) else {
            return
        }

        let point = convert(
            location,
            to: page
        )

        guard let annotation = page.annotations.first(where: {
            $0.type == "Highlight" &&
            $0.bounds.contains(point)
        }) else {
            return
        }

        let groupID = annotation.userName

        let groupedAnnotations: [PDFAnnotation]

        if let groupID, !groupID.isEmpty {
            groupedAnnotations = page.annotations.filter {
                $0.type == "Highlight" &&
                $0.userName == groupID
            }
        } else {
            groupedAnnotations = [annotation]
        }

        let sortedAnnotations = groupedAnnotations.sorted {
            $0.bounds.midY > $1.bounds.midY
        }

        let selectedText = sortedAnnotations.compactMap { item in
            page.selection(for: item.bounds)?.string?
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty }
            .joined(separator: " ")

        guard !selectedText.isEmpty else {
            return
        }
        
        let pageIndex = document.index(for: page)

        guard pageIndex >= 0 else {
            return
        }

        onHighlightTapped?(selectedText, pageIndex)
    }
    
    override func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith
        otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
    
    @objc private func pageDidChange() {
        guard restorePageIndex == nil else { return }
        onPageChanged?()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func buildMenu(with builder: UIMenuBuilder) {
        super.buildMenu(with: builder)
        guard builder.system == .context else { return }
        if let selection = currentSelection,
           let text = selection.string,
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {

            cachedSelectedText = text

            if let document = document,
               let page = selection.pages.first {
                let index = document.index(for: page)
                cachedSelectedPageIndex = index >= 0 ? index : nil
            } else {
                cachedSelectedPageIndex = nil
            }
        }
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
        let explain = UIAction(title: "AI Explain", image: UIImage(systemName: "lightbulb")) {
            [weak self] _ in
            self?.onExplain?()
        }
        let addToNotes = UIAction(
            title: "Add to Notes",
            image: UIImage(systemName: "note.text.badge.plus")
        ) { [weak self] _ in
            self?.onAddToNotes?()
        }
        let listen = UIAction(title: "Read Aloud", image: UIImage(systemName: "speaker.wave.2")) {
            [weak self] _ in
            self?.onSpeak?()
        }
        let custom = UIMenu(
            title: "CellarS", options: .displayInline,
            children: [highlightMenu, remove, addToNotes, simplify, explain, listen])
        builder.insertChild(custom, atStartOfMenu: .standardEdit)
    }
}
