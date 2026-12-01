//
//  ProfileView.swift
//  CellarS.UI
//
//  Profile with an always-visible Settings button.
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var showSettings = false
    @AppStorage(CellarSDisplayPreferences.appearanceKey) private var appearance = 0
    @AppStorage(CellarSDisplayPreferences.textSizeKey) private var interfaceTextSize = 1.0

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            ZStack(alignment: .topTrailing) {
                (colorScheme == .dark ? Color.black : Color(hex: 0xB7F9F5))
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {
                        ProfileHeaderView()
                            .padding(.top, 60)

                        BookshelfHighlightView()
                            .padding(.top, 10)
                            .padding(.leading, 20)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Publishing")
                                .font(.headline)
                            NavigationLink {
                                PublisherProfileView()
                            } label: {
                                Label(auth.isPublisherProfile ? "Publisher profile" : "Become a publisher", systemImage: "building.2")
                            }
                            if auth.isPublisherProfile {
                                Button {
                                    auth.openPublisherWorkspace()
                                } label: {
                                    Label("Open publisher workspace", systemImage: "arrow.right.circle")
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        
                        HorizontalBooksSectionView(
                            title: "My Book",
                            images: myBook.map(\.coverImageUrl)
                        )
                        .padding(.top, 10)
                        .padding(.leading, 20)

                        HorizontalBooksSectionView(
                            title: "My Collection",
                            images: myCollection.map(\.coverImageUrl)
                        )
                        .padding(.top, 10)
                        .padding(.leading, 20)

                    }
                }

                // Placed in the page itself instead of the navigation toolbar.
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(colorScheme == .dark ? Color.white : Color(hex: 0x164B60))
                        .frame(width: 44, height: 44)
                        .background(colorScheme == .dark ? Color(white: 0.18) : .white.opacity(0.65), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Settings")
                .padding(.top, 8)
                .padding(.trailing, 18)
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack {
                    SettingsView()
                        .environmentObject(auth)
                }
                .preferredColorScheme(CellarSDisplayPreferences.colorScheme(for: appearance))
                .dynamicTypeSize(CellarSDisplayPreferences.dynamicTypeSize(for: interfaceTextSize))
            }
        }
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthStore())
}
