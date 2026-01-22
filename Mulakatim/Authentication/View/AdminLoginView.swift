//
//  AdminLogin.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 21.01.2026.
//

import SwiftUI
import Combine

struct AdminLoginView: View {
    
    @ObservedObject var viewModel:AuthViewModel
    @State private var email=""
    @State private var password=""
    
    
    var body: some View {
        VStack(spacing: 12){
            Text("Admin Girişi")
                .font(.title)
                .bold()
            TextField("Eposta: ",text: $email)
                .textFieldStyle(.roundedBorder)
                .autocapitalization(.none)
            SecureField("Şifre: ",text: $password)
                .textFieldStyle(.roundedBorder)
            
            if let message = viewModel.message{
                Text(message)
                    .foregroundColor(.red)
                    .font(.caption)
            }
            Button("Giriş Yap"){
                viewModel.login(email: email, password: password, selectedRole: .admin)
            }

            
        }
    }
}

#Preview {
    AdminLoginView(viewModel: AuthViewModel())
}
