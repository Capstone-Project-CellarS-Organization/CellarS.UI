//
//  EducatorNavigationTabView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-11-23.
//


import SwiftUI

struct EducatorNavigationTabView: View {
    
    var body: some View {
        TabView {
            
            Tab("Classes", systemImage: "person.3") {
                EduccatorClassesView()
            }
            
            Tab("Analytics", systemImage: "chart.bar.xaxis") {
                EducatorAnalyticsView()
            }
            
            Tab("Account", systemImage: "person") {
                AccountViewMinimal()
            }
        }
    }
}

#Preview {
    EducatorNavigationTabView()
        .environmentObject(AuthStore())
}
