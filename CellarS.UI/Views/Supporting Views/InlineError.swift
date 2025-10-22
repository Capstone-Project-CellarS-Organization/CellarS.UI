//
//  InlineError.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import Foundation
import SwiftUI

struct InlineError: View {
    var message: String
    
    init(_ message: String) {
        self.message = message
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.red)
        .font(.footnote)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 2)
    }
}
