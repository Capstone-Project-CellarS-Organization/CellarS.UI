import CryptoKit
import SwiftUI

struct BookReaderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    let fileURL: URL
    let title: String
    let bookID: Int
    let userID: String
    let watermark: String
    let expiresAt: Date?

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
            storageID: storageID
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
        .task(id: expiresAt) {
            guard let expiresAt else { return }

            let remaining = expiresAt.timeIntervalSinceNow

            if remaining > 0 {
                do {
                    try await Task.sleep(for: .seconds(remaining))
                } catch {
                    return
                }
            }

            guard !Task.isCancelled else { return }

            if Date() >= expiresAt {
                dismiss()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active,
               let expiresAt,
               Date() >= expiresAt {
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
