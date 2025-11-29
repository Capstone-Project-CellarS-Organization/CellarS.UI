//
//  SettingsView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-10-26.
//

import SwiftUI

struct SettingsView: View {
    
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var systemScheme
    
    @AppStorage("appColorScheme") private var appColorScheme: String = "system"
    
    @State private var isLightModel: Bool = true
    @State private var isAutomatic: Bool = true
    @State private var textSize: Double = 0.5
    
    @State private var showReaderGuide = false
    
    var body: some View {
        ZStack {
            AppBackground()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    Text("Setting")
                        .font(.title2)
                        .bold()
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 8)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Appearance")
                            .font(.headline)
                        
                        HStack {
                            appearanceOption(title: "Light",
                                             isSelected: !isAutomatic && isLightModel) {
                                isLightModel = true
                                isAutomatic = false
                                appColorScheme = "light"
                            }
                            
                            Spacer()
                            
                            appearanceOption(title: "Dark",
                                             isSelected: !isAutomatic && !isLightModel) {
                                isLightModel = false
                                isAutomatic = false
                                appColorScheme = "dark"
                            }
                        }
                        
                        HStack {
                            Text("Authmatic")
                                .font(.subheadline)
                            
                            Spacer()
                            
                            Toggle("", isOn: Binding(
                                get: { isAutomatic },
                                set: { newValue in
                                    isAutomatic = newValue
                                    if newValue {
                                        appColorScheme = "system"
                                    } else {
                                        appColorScheme = isLightModel ? "light": "dark"
                                    }
                                })
                            )
                                .labelsHidden()
                        }
                        
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Other Setting")
                            .font(.headline)
                        
                        settingRow(icon: "person.circle",
                                   title: "My Information")
                        
                        settingRow(icon: "creditcard",
                                   title: "My Payment")
                        
                        settingRow(icon: "arrow.down.circle",
                                   title: "My Download")
                        
                        settingRow(icon: "book",
                                   title: "Reader's Guide"){
                            showReaderGuide = true
                        }
                        
                        settingRow(icon: "questionmark.circle",
                                   title: "Frequently asked questions")
                        
                        settingRow(icon: "icloud",
                                   title: "Cloud Sync")
                        
                        settingRow(icon: "rectangle.portrait.and.arrow.right",
                                   title: "Log out",
                                   isDestructive: true) {
                            auth.signOut()
                            dismiss()
                        }
                    }
                    
                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
                .onAppear {
                    switch appColorScheme {
                    case "light":
                        isAutomatic = false
                        isLightModel = true
                    case "dark":
                        isAutomatic = false
                        isLightModel = false
                    default:
                        isAutomatic = true
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showReaderGuide) {
            ReaderGuideView()
        }
    }
    
    
    private func settingRow(icon: String,
                            title: String,
                            isDestructive: Bool = false,
                            action: @escaping () -> Void = {}) -> some View {
        Button {
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.subheadline)
                Spacer()
            }
            .padding()
            .background(
                isDestructive
                ? Color.red.opacity(0.15)
                : Color(.secondarySystemBackground)
            )
            .foregroundColor(isDestructive ? .red : .primary)
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
    
    private func appearanceOption(title: String,
                                  isSelected: Bool,
                                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(isSelected ? Color.blue : Color.clear)
                    .frame(width: 10, height: 10)
                    .overlay(
                        Circle().stroke(Color.blue, lineWidth: 1)
                    )
                Text(title)
                    .font(.subheadline)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environmentObject(AuthStore())
    }
}
