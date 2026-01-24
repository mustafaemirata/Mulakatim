//
//  RegisterView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 23.01.2026.
//

import SwiftUI

struct RegisterView: View {
    @ObservedObject var vm: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    
    var body: some View {
        VStack(spacing: 25) {
            VStack(spacing: 8) {
                Image(systemName: "person.badge.plus")
                    .font(.system(size: 60))
                    .foregroundStyle(.blue)
                    .padding(.bottom, 10)
                
                Text("Yeni Hesap Oluştur")
                    .font(.title).bold()
                
                Text("Mülakat yolculuğuna başlamak için bilgileri doldur.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 20)
            
            VStack(spacing: 16) {
                TextField("E-posta Adresiniz", text: $email)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .loginFieldStyle(icon: "envelope.fill")
                
                SecureField("Şifreniz", text: $password)
                    .loginFieldStyle(icon: "lock.fill")
                
                SecureField("Şifre Tekrar", text: $confirmPassword)
                    .loginFieldStyle(icon: "lock.shield.fill")
            }
            .padding(.horizontal)
            
            // Hata Mesajı
            if let errorMessage = vm.message {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Button {
                if password == confirmPassword {
                    Task{
                        await vm.register(email: email, password: password)

                    }
                } else {
                    vm.message = "Şifreler uyuşmuyor."
                }
            } label: {
                Text("Hesap Oluştur")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            .controlSize(.large)
            .padding(.horizontal)
            
            Spacer()
            
            // Geri Dönüş Butonu
            Button {
                dismiss()
            } label: {
                HStack {
                    Text("Zaten hesabım var,")
                        .foregroundColor(.secondary)
                    Text("Giriş Yap")
                        .bold()
                }
                .font(.subheadline)
            }
            .padding(.bottom, 20)
        }
        .navigationBarBackButtonHidden(true)
    }
}
