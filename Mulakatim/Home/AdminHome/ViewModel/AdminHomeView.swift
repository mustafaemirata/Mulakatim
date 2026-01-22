//
//  AdminHomeView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 21.01.2026.
//

import SwiftUI

struct AdminHomeView: View {
    @ObservedObject var viewModel: AuthViewModel

    var body: some View {
        VStack {
            Text("Admin Paneline Hoş Geldiniz")
                .font(.title)
            
            Button("Çıkış Yap") {
                try? viewModel.logout()
            }
            .padding()
            .buttonStyle(.borderedProminent)
        }
    }
}

#Preview {
    AdminHomeView(viewModel: AuthViewModel())
}
