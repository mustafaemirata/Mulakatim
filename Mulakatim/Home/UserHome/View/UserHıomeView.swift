//
//  UserHıomeView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 21.01.2026.
//

import SwiftUI

struct UserHomeView: View {
    @ObservedObject var viewModel: AuthViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.blue)
                
                Text("Aday Paneline Hoş Geldiniz")
                    .font(.title2).bold()
                
                Text("Başvurularınızı buradan yönetebilirsiniz.")
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Button(role: .destructive) {
                    try? viewModel.logout()
                } label: {
                    Text("Oturumu Kapat")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .padding()
            }
            .navigationTitle("Aday Sayfası")
        }
    }
}

#Preview {
    UserHomeView(viewModel: AuthViewModel())
}
