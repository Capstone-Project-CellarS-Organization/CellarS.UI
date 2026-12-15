import SwiftUI
import PhotosUI
import UIKit
import ImageIO

struct AccountViewMinimal: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.colorScheme) private var colorScheme

    @StateObject private var pictureStore = ProfilePictureStore()
    @State private var selectedPhoto: PhotosPickerItem?

    private var themeBackground: Color {
        colorScheme == .dark ? .black : Color(hex: 0xB7F9F5)
    }

    private var cardBackground: Color {
        Color(uiColor: .secondarySystemGroupedBackground)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        avatarPicker

                        if pictureStore.imageData != nil {
                            Button("Remove photo", role: .destructive) {
                                Task { await pictureStore.remove() }
                            }
                            .font(.caption)
                            .disabled(pictureStore.isSaving || pictureStore.isLoading)
                        }

                        if let error = pictureStore.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .multilineTextAlignment(.center)
                        }

                        Text(auth.name ?? "Account")
                            .font(.title2.bold())
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)

                        Text(auth.role.rawValue)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(cardBackground, in: Capsule())
                    }
                    .padding(.vertical, 16)

                    VStack(alignment: .leading, spacing: 16) {
                        Text("Account information")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        accountRow("Email", value: auth.email ?? "", icon: "envelope")
                        Divider()
                        accountRow("Account role", value: auth.role.rawValue, icon: "person.badge.shield.checkmark")
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(cardBackground, in: RoundedRectangle(cornerRadius: 18))

                    Button(role: .destructive) {
                        Task {
                            await auth.logout()
                        }
                    } label: {
                        Label("Log out", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.headline)
                            .foregroundStyle(colorScheme == .dark ? Color(red: 1, green: 0.45, blue: 0.45) : Color(red: 0.7, green: 0.08, blue: 0.08))
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(cardBackground, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: 520)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(themeBackground.ignoresSafeArea())
            .task(id: auth.token) {
                pictureStore.configure(token: auth.token)
                await pictureStore.load()
            }
            .task(id: selectedPhoto) {
                guard let item = selectedPhoto, let token = auth.token else { return }
                defer { if selectedPhoto == item { selectedPhoto = nil } }
                do {
                    guard let data = try await item.loadTransferable(type: Data.self),
                          let jpeg = makeJPEG(data) else {
                        if !Task.isCancelled && auth.token == token {
                            pictureStore.reportSelectionError("Unable to read this photo.")
                        }
                        return
                    }
                    guard !Task.isCancelled, auth.token == token, selectedPhoto == item else { return }
                    pictureStore.configure(token: token)
                    await pictureStore.upload(jpeg: jpeg)
                } catch {
                    guard !Task.isCancelled, auth.token == token else { return }
                    pictureStore.reportSelectionError(error.localizedDescription)
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(themeBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }

    @MainActor
    private var avatarPicker: some View {
        let imageData = pictureStore.imageData
        let isBusy = pictureStore.isLoading || pictureStore.isSaving
        let borderColor = themeBackground
        let isDisabled = auth.token == nil
            || isBusy
            || selectedPhoto != nil

        return PhotosPicker(
            selection: $selectedPhoto,
            matching: .images
        ) {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let data = imageData,
                       let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .foregroundStyle(.primary)
                    }
                }
                .frame(width: 100, height: 100)
                .clipShape(Circle())
                .overlay {
                    if isBusy {
                        Circle().fill(.ultraThinMaterial)
                        ProgressView()
                    }
                }

                Image(systemName: "camera.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(
                        Color(hex: 0x164B60),
                        in: Circle()
                    )
                    .overlay {
                        Circle()
                            .strokeBorder(borderColor, lineWidth: 2)
                    }
            }
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel("Change profile picture")
        .accessibilityHint("Choose a photo from your library")
    }

    private func makeJPEG(_ data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 1024
              ] as CFDictionary) else { return nil }
        return UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.8)
    }

    private func accountRow(_ title: String, value: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .frame(width: 24)
                .foregroundStyle(.primary)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                Text(value.isEmpty ? "Not available" : value)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
