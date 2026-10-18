//
//  CellarSDisplayPreferences.swift
//  CellarS.UI
//
//  Created by Xincheng Wu on 2026-10-18.
//



import SwiftUI

enum CellarSDisplayPreferences {
    static let appearanceKey = "cellars.appearance"
    static let textSizeKey = "cellars.interfaceTextSize"

    static func colorScheme(for appearance: Int) -> ColorScheme? {
        switch appearance {
        case 1:
            return .light
        case 2:
            return .dark
        default:
            return nil
        }
    }

    static func dynamicTypeSize(for scale: Double) -> DynamicTypeSize {
        switch scale {
        case ..<0.85:
            return .xSmall
        case ..<0.95:
            return .small
        case ..<1.05:
            return .medium
        case ..<1.15:
            return .large
        case ..<1.25:
            return .xLarge
        case ..<1.35:
            return .xxLarge
        default:
            return .xxxLarge
        }
    }
}

