//
//  TextFieldModifier.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 23.01.2026.
//

import SwiftUI

import SwiftUI

struct TextFieldModifier: ViewModifier {
    var iconName: String
    
    func body(content: Content) -> some View {
        HStack(spacing: 15) {
            Image(systemName: iconName)
                .foregroundColor(.blue.opacity(0.7))
                .frame(width: 20)
            
            content
                .font(.body)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.blue.opacity(0.1), lineWidth: 1)
        )
    }
}

extension View {
    func loginFieldStyle(icon: String) -> some View {
        self.modifier(TextFieldModifier(iconName: icon))
    }
}
