import PDFKit
import SwiftUI

struct BookReaderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    let fileURL: URL
    let title: String
    let watermark: String
    let expiresIn: TimeInterval?
    let bookID: Int
    let userID: String
    let token: String

    @State private var position = ReaderPosition(page: 0, pageCount: 0)
    @State private var resumePage: Int?
    @State private var didLoadSavedPosition = false

    var body: some View {
        ZStack {
            PDFDocumentView(fileURL: fileURL, initialPage: resumePage) { page, pageCount in
                position = ReaderPosition(page: page, pageCount: pageCount)
            }
            WatermarkOverlay(text: watermark)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadSavedPosition()
        }
        .task(id: position) {
            guard didLoadSavedPosition, position.pageCount > 0, !token.isEmpty else { return }
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            await savePosition()
        }
        .task {
            guard let expiresIn else { return }
            if expiresIn <= 0 {
                dismiss()
                return
            }
            try? await Task.sleep(for: .seconds(expiresIn))
            if !Task.isCancelled { dismiss() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .inactive || phase == .background {
                dismiss()
            }
        }
    }

    private func loadSavedPosition() async {
        guard !token.isEmpty else {
            didLoadSavedPosition = true
            return
        }
        let url = APIConfiguration.baseURL.appendingPathComponent("readers/me/progress/\(bookID)")
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let saved = try? JSONDecoder().decode(ReadingProgressPayload.self, from: data),
              let location = saved.currentLocation,
              let page = Int(location.split(separator: "/").first ?? ""), page > 0 else {
            didLoadSavedPosition = true
            return
        }
        resumePage = page - 1
        didLoadSavedPosition = true
    }

    private func savePosition() async {
        guard position.pageCount > 0,
              var request = try? URLRequest(url: APIConfiguration.baseURL.appendingPathComponent("readers/me/progress/\(bookID)"), method: "PUT", body: ProgressUpdate(
                progressPct: Decimal((position.page + 1) * 100) / Decimal(position.pageCount),
                currentLocation: "\(position.page + 1)/\(position.pageCount)"
              )) else { return }
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        _ = try? await URLSession.shared.data(for: request)
    }
}

private struct ReaderPosition: Equatable, Hashable {
    let page: Int
    let pageCount: Int
}

private struct ReadingProgressPayload: Decodable {
    let currentLocation: String?
}

private struct ProgressUpdate: Encodable {
    let progressPct: Decimal
    let currentLocation: String
}

private extension URLRequest {
    init<Body: Encodable>(url: URL, method: String, body: Body) throws {
        self.init(url: url)
        httpMethod = method
        httpBody = try JSONEncoder().encode(body)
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
    let initialPage: Int?
    let onPageChange: (Int, Int) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPageChange: onPageChange)
    }

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = PDFDocument(url: fileURL)
        context.coordinator.attach(to: view)
        goToInitialPage(in: view, coordinator: context.coordinator)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        context.coordinator.onPageChange = onPageChange
        if view.document?.documentURL != fileURL {
            view.document = PDFDocument(url: fileURL)
        }
        goToInitialPage(in: view, coordinator: context.coordinator)
    }

    private func goToInitialPage(in view: PDFView, coordinator: Coordinator) {
        guard let initialPage,
              coordinator.appliedInitialPage != initialPage,
              let document = view.document,
              document.pageCount > initialPage,
              let page = document.page(at: initialPage) else { return }
        coordinator.appliedInitialPage = initialPage
        view.go(to: page)
    }

    final class Coordinator: NSObject {
        var onPageChange: (Int, Int) -> Void
        var appliedInitialPage: Int?
        private var observer: NSObjectProtocol?

        init(onPageChange: @escaping (Int, Int) -> Void) {
            self.onPageChange = onPageChange
        }

        func attach(to view: PDFView) {
            observer = NotificationCenter.default.addObserver(
                forName: .PDFViewPageChanged,
                object: view,
                queue: .main
            ) { [weak self, weak view] _ in
                guard let self, let view, let document = view.document,
                      let page = view.currentPage else { return }
                self.onPageChange(document.index(for: page), document.pageCount)
            }
        }

        deinit {
            if let observer { NotificationCenter.default.removeObserver(observer) }
        }
    }
}
