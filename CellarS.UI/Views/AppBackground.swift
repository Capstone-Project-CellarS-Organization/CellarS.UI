//
//  AppBackground.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2025-11-29.
//

import SwiftUI

struct AppBackground: View {
    @AppStorage("appColorScheme") private var appColorScheme: String = "system"
    @Environment(\.colorScheme) private var systemScheme

    private var color: Color {
        switch appColorScheme {
        case "light":
          
            return Color(hex: 0xB7F9F5)
        case "dark":
         
            return Color(red: 0.07, green: 0.07, blue: 0.08)   
        default: // system
            return systemScheme == .light
                ? Color(hex: 0xB7F9F5)
                : Color(red: 0.07, green: 0.07, blue: 0.08)
        }
    }

    var body: some View {
        color.ignoresSafeArea()
    }
}
