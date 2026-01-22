//
//  UserView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 21.01.2026.
//

import SwiftUI

struct UserLoginView: View {
    @ObservedObject var vm: AuthViewModel
    
    @State private var email = ""
    @State private var password = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.fill")
                .font(.system(size: 60))
                .foregroundStyle(.blue)
            
            Text("Aday Girişi")
                .font(.title).bold()
            
            VStack(alignment: .leading, spacing: 12) {
                TextField("E-posta Adresiniz", text: $email)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)
                
                SecureField("Şifreniz", text: $password)
                    .textFieldStyle(.roundedBorder)
            }
            .padding(.horizontal)
            
            if let errorMessage = vm.message {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
                    .multilineTextAlignment(.center)
            }
            
            Button {
                vm.login(email: email, password: password, selectedRole: .user)
            } label: {
                Text("Giriş Yap")
                    .frame(maxWidth: .infinity)
                    .bold()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal)
            
            Spacer()
        }
        .padding(.top, 40)
    }
}

#Preview {
    UserLoginView(vm: AuthViewModel())
}
