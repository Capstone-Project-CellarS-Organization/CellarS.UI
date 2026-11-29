//
//  ProfileView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-22.
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var showSettings = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: 0xB7F9F5)
                    .edgesIgnoringSafeArea(.top)
                
                VStack {
                    ScrollView {
                        ProfileHeaderView()
                            .padding(.top, 16)
                        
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
                            images: myBook.map(\.coverImageUrl!)
                        )
                        .padding(.top, 10)
                        .padding(.leading, 20)
                        
                        HorizontalBooksSectionView(
                            title: "My Collection",
                            images: myCollection.map(\.coverImageUrl!)
                        )
                        .padding(.top, 10)
                        .padding(.leading, 20)
                        
                        LogoutButton {
                            Task {
                                await auth.logout()
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 16)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink(destination: SettingsView()) {
                            Image(systemName: "gearshape")
                        }
                    }
                }
            }
        }
    }
}


#Preview {
    ProfileView()
}
