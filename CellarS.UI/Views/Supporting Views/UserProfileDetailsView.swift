import SwiftUI
import PhotosUI
import ImageIO

struct UserProfileDetailsView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var picture = ProfilePictureStore()
    @State private var selection: PhotosPickerItem?
    @State private var isPreparing = false
    @State private var confirmingRemoval = false

    var body: some View {
        VStack(spacing: 10) {
            Group {
                if let data = picture.imageData, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable().scaledToFit().foregroundStyle(.secondary)
                }
            }
            .frame(width: 150, height: 150)
            .clipShape(Circle())
            .accessibilityHidden(true)

            Text(auth.name ?? "User")
                .readerFont(.title)
                .multilineTextAlignment(.center)
            Text(auth.email ?? "")
                .readerFont(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)

            PhotosPicker(selection: $selection, matching: .images, preferredItemEncoding: .compatible) {
                Label("Change photo", systemImage: "photo")
            }
            .disabled(auth.token == nil || picture.isSaving || isPreparing)
            .accessibilityHint("Choose a new profile picture from your photo library.")

            if picture.imageData != nil {
                Button("Remove photo", role: .destructive) { confirmingRemoval = true }
                    .disabled(picture.isSaving || isPreparing)
            }
            if picture.isSaving || isPreparing {
                ProgressView("Saving photo…")
            } else if picture.isLoading {
                ProgressView("Loading photo…")
            }
            if let error = picture.errorMessage {
                Text(error)
                    .readerFont(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Reload photo") { Task { await picture.load() } }
                    .disabled(picture.isSaving || isPreparing)
            }
        }
        .task(id: auth.token) {
            picture.configure(token: auth.token)
            await picture.load()
        }
        .onChange(of: auth.token) { _, token in
            // Clear immediately, before an asynchronous response from the previous account arrives.
            selection = nil
            picture.configure(token: token)
        }
        .task(id: selection) {
            guard let item = selection, let token = auth.token else { return }
            isPreparing = true
            defer { isPreparing = false }
            do {
                guard let original = try await item.loadTransferable(type: Data.self) else {
                    throw AuthError.server("This photo could not be opened. Please choose another.")
                }
                try Task.checkCancellation()
                let jpeg = try Self.preparePhoto(original)
                guard auth.token == token else { return }
                await picture.upload(jpeg: jpeg)
            } catch {
                if auth.token == token && !Task.isCancelled {
                    picture.reportSelectionError(error.localizedDescription)
                }
            }
            if !Task.isCancelled { selection = nil }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && !isPreparing {
                Task { await picture.load() }
            }
        }
        .confirmationDialog("Remove your profile photo?", isPresented: $confirmingRemoval, titleVisibility: .visible) {
            Button("Remove photo", role: .destructive) { Task { await picture.remove() } }
        } message: {
            Text("The default user icon will be shown.")
        }
    }

    private static func preparePhoto(_ data: Data) throws -> Data {
        // Downsample before decoding a full-resolution camera image, and normalize orientation.
        guard data.count <= 30 * 1024 * 1024,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 512,
                kCGImageSourceShouldCacheImmediately: true
              ] as CFDictionary),
              let jpeg = UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.85) else {
            throw AuthError.server("Choose a supported photo smaller than 30 MB.")
        }
        return jpeg
    }
}
