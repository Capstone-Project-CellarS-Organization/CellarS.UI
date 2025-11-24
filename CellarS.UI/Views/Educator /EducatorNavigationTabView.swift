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
            //pretty cool but i found out person.3 shows a default system image of 3 ppl standing together
            Tab("Classes", systemImage: "person.3") {
                EduccatorClassesView()
            }
            //Tab("Analytics", systemImage: "chart.bar.xaxis") {
            //EducatorAnalyticsView()
            //}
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
