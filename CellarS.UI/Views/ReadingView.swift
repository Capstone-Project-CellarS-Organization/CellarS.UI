//
//  ReadingView.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-26.
//

import SwiftUI
import UIKit

struct SimplifyResponse: Decodable {
    let simplifiedText: String
}

class ReadingViewModel: ObservableObject {
    @Published var aiResult: SimplifyResponse?
    @Published var isShowingAISheet: Bool = false
    @Published var isLoadingAI: Bool = false
    @Published var errorMessage: String?

    // enter backend address
    private let baseURL = URL(string: "http://10.16.141.148:5147")!

    func callAISimplify(text: String, mode: String = "simple") {
        guard let url = URL(string: "/api/ai/simplify", relativeTo: baseURL) else { return }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        

        let body: [String: Any] = [
            "text": text,
            "mode": mode,
            "language": "en"
        ]

        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        errorMessage = nil
        isLoadingAI = true

        URLSession.shared.dataTask(with: req) { data, response, error in
            DispatchQueue.main.async {
                self.isLoadingAI = false
            }

            if let error = error {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                }
                return
            }

            guard let data = data else { return }

            do {
                let decoded = try JSONDecoder().decode(SimplifyResponse.self, from: data)
                DispatchQueue.main.async {
                    self.aiResult = decoded
                    self.isShowingAISheet = true
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to parse AI response."
                }
            }
        }.resume()
    }
}

struct TextHighlight: Identifiable, Hashable{
    let id = UUID()
    let range: NSRange
}

struct ReadingView: View {
    @StateObject private var vm = ReadingViewModel()
    @Environment(\.dismiss) private var dismiss
    

    // fake book
    @State private var pageText: String = """
    Emotions are crucial for forming and maintaining social bonds, and effectively communicating them is vital for achieving positive outcomes in individuals and groups1. Thus, individuals with strong skills in recognizing, understanding, expressing, and responding to emotions (often summarized under the term ability emotional intelligence or ability EI2) often achieve better outcomes across different life domains, such as the workplace. For example, individuals with higher knowledge about emotions and emotion regulation strategies are perceived as warmer and more competent during workplace conflicts3. Conversely, poor emotional communication and management can lead to adverse outcomes, including loss of social support, impaired mental health, and group disintegration1.

    Based on such findings, the field of affective computing has set out to embed ability EI into machines and applications like chatbots and virtual assistants in order to enhance socio-emotional outcomes among their users. Since Rosalind Picard’s seminal work in the late 1990s4, affective computing and robotics have made remarkable progress, propelled by advancements in machine learning, neural networks, natural language processing, and other subdomains within artificial intelligence (AI). For example, automatic emotion recognition from video, audio, and text is now on par with human-level accuracy, even with naturalistic stimuli5, and numerous applications to improve socio-emotional outcomes in healthcare, education, workplace, and other domains have been developed (for a review, see6). These include, for instance, socially assistive robots providing companionship and support7, conversational agents enhancing the learning process in online educational settings by adapting to the emotional states of the learners8, and tools that advise managers on how to improve workplace morale and productivity based on employee mood and well-being obtained from conversational surveys9.

    Despite these advances, however, the scope of many affective AI applications remains relatively narrow, with conversational agents often being limited to specific topics and lacking the ability to learn from and adapt to individual users6,7. To overcome these limitations, researchers have argued that the currently relatively independent subfields of affective computing—emotion recognition, generation, and application—need to be unified and more seamlessly integrated into AI systems to enable a more general affective AI that is applicable beyond isolated use cases5.
    """
    
    @State private var selectedText: String = ""
    @State private var aiSourceText: String = ""
    @State private var selectedRange: NSRange? = nil
    @State private var highlights: [TextHighlight] = []

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                ZStack {
                    Color(UIColor.systemGray5)
                        .ignoresSafeArea()

                    VStack {
                        Spacer(minLength: 12)

                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.white)
                                .shadow(radius: 4)
                                .overlay(
                                    HighlightableTextView(
                                        text: pageText, selectedText: $selectedText, selectedRange: $selectedRange, highlights: highlights.map { $0.range }
                                    )
                                )
                        }
                        .frame(maxHeight: .infinity)
                        .padding(.horizontal, 16)

                        Spacer(minLength: 12)
                    }
                }
            }

            // AI button + Highlight button
            VStack {
                Spacer()
                HStack(spacing: 16) {
                    Button {
                        addHighlightFromSelection()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "highlighter")
                            Text("Highlight")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(canHighlight ? Color.yellow : Color.gray)
                        .foregroundColor(.black)
                        .cornerRadius(999)
                        .shadow(radius: 4)
                    }
                    .disabled(!canHighlight)
                    
                    Spacer()
                    
                    Button {
                        let trimmed = trimmedSelectedText
                        guard !trimmed.isEmpty else {return}
                        aiSourceText = trimmed
                        vm.callAISimplify(text: trimmed, mode: "simple")
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "wand.and.stars")
                            Text("AI Simplify")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            trimmedSelectedText.isEmpty
                            ? Color.gray
                            : Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(999)
                        .shadow(radius: 4)
                    }
                    .disabled(trimmedSelectedText.isEmpty)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }

            // Loading
            if vm.isLoadingAI {
                Color.black.opacity(0.3).ignoresSafeArea()
                ProgressView("Asking AI…")
                    .padding()
                    .background(.ultraThinMaterial)
                    .cornerRadius(12)
            }
        }
        .sheet(isPresented: $vm.isShowingAISheet) {
            if let result = vm.aiResult {
                AISimplifyResultView(originalText: aiSourceText, simplifiedText: result.simplifiedText)
            } else {
                Text("No AI result.")
                    .padding()
            }
        }
        .alert("Error", isPresented: Binding(
            get: { vm.errorMessage != nil },
            set: { _ in vm.errorMessage = nil }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(vm.errorMessage ?? "")
        }
    }
    
    private var trimmedSelectedText: String {
        selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var canHighlight: Bool {
        if let range = selectedRange {
            return range.length > 0
        }
        return false
    }
    
    private func addHighlightFromSelection() {
        guard let range = selectedRange, range.length > 0 else {
            return
        }
        
        if let idx = highlights.firstIndex(where: { existing in
            
            NSIntersectionRange(existing.range, range).length > 0
        }) {
            highlights.remove(at: idx)
        } else {
            highlights.append(TextHighlight(range: range))
        }

        selectedRange = nil
        selectedText = ""
    }
    

    private var topBar: some View {
        HStack {
           
            Spacer()

            VStack(spacing: 2) {
                Text("214 / 1420")
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
            }

            Spacer()

            HStack(spacing: 18) {
                Image(systemName: "textformat.size")
                Image(systemName: "magnifyingglass")
                Image(systemName: "line.3.horizontal")
            }
            .font(.system(size: 16))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color.black)
    }
}

struct AISimplifyResultView: View {
    let originalText: String
    let simplifiedText: String

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Original")
                    .font(.headline)
                ScrollView {
                    Text(originalText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Divider()
                    .padding(.vertical, 4)

                Text("Simplified")
                    .font(.headline)
                ScrollView {
                    Text(simplifiedText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("AI Simplify")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct HighlightableTextView: UIViewRepresentable {
    let text: String
    @Binding var selectedText: String
    @Binding var selectedRange: NSRange?
    var highlights: [NSRange]

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.isEditable = false
        tv.isSelectable = true
        tv.backgroundColor = .clear
        tv.delegate = context.coordinator
        tv.textContainerInset = UIEdgeInsets(top: 16, left: 12, bottom: 16, right: 12)
        tv.isScrollEnabled = true
        tv.showsVerticalScrollIndicator = false
        updateAttributedText(for: tv)
        return tv
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        context.coordinator.parent = self
        updateAttributedText(for: uiView)
    }

    private func updateAttributedText(for textView: UITextView) {
        let attributed = NSMutableAttributedString(string: text)
        let nsText = text as NSString
        let fullRange = NSRange(location: 0, length: nsText.length)

        // Base attributes
        attributed.addAttribute(
            .font,
            value: UIFont.preferredFont(forTextStyle: .body),
            range: fullRange
        )
        attributed.addAttribute(
            .foregroundColor,
            value: UIColor.black,
            range: fullRange
        )

        // Apply highlight background
        for range in highlights {
            if NSMaxRange(range) <= fullRange.length {
                attributed.addAttribute(
                    .backgroundColor,
                    value: UIColor.systemYellow.withAlphaComponent(0.4),
                    range: range
                )
            }
        }

        textView.attributedText = attributed
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    class Coordinator: NSObject, UITextViewDelegate {
        var parent: HighlightableTextView

        init(parent: HighlightableTextView) {
            self.parent = parent
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            let range = textView.selectedRange
            guard range.length > 0 else {
                DispatchQueue.main.async {
                    self.parent.selectedText = ""
                    self.parent.selectedRange = nil
                }
                return
            }

            if let nsText = textView.text as NSString? {
                let selected = nsText.substring(with: range)
                DispatchQueue.main.async {
                    self.parent.selectedText = selected
                    self.parent.selectedRange = range
                }
            }
        }
    }
}


#Preview {
    ReadingView()
}
