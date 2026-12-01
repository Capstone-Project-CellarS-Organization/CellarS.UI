import CryptoKit
import SwiftUI

struct BookReaderView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    let fileURL: URL
    let title: String
    let bookID: Int
    let userID: String
    let watermark: String
    let expiresIn: TimeInterval?

    private var storageID: String {
        let identity =
            "\(APIConfiguration.baseURL.absoluteString)|user:\(userID)|book:\(bookID)"

        return SHA256.hash(data: Data(identity.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }

    var body: some View {
        InteractivePDFReaderView(
            fileURL: fileURL,
            title: title,
            storageID: storageID,
            onProgressChanged: { page, totalPages in
                ReadingProgressService.shared.enqueue(
                    bookID: bookID, userID: userID, page: page,
                    totalPages: totalPages, auth: auth
                )
            }
        )
        .id(storageID)
        .overlay {
            WatermarkOverlay(text: watermark)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Done") {
                    dismiss()
                }
            }
        }
        .task(id: expiresIn) {
            guard let expiresIn else { return }

            if expiresIn <= 0 {
                dismiss()
                return
            }

            do {
                try await Task.sleep(for: .seconds(expiresIn))
            } catch {
                return
            }

            guard !Task.isCancelled else { return }
            dismiss()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .inactive || phase == .background {
                dismiss()
            }
        }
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
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
            .rotationEffect(.degrees(-28))
        }
    }
}
